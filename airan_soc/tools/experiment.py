#!/usr/bin/env python3
"""Plan isolated XiangShan experiments. Never builds or programs hardware."""
import argparse, hashlib, json, re, shlex, subprocess
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
PROFILE_DIR = ROOT / 'experiments/profiles'
REQUIRED = {'schema_version','name','purpose','generator_repo','cpu_config','num_cores','issue','llc','clock_hz','rtc_hz','jvm_xmx','cache_policy','isa_change_id','fpga_integration_verified','firtool'}
def digest(b): return hashlib.sha256(b).hexdigest()
def validate(p):
    if set(p) != REQUIRED: raise ValueError('Profile fields do not match schema')
    if p['schema_version'] != 1: raise ValueError('Unsupported schema')
    if not re.fullmatch(r'[a-z0-9][a-z0-9-]*', p['name']): raise ValueError('Invalid name')
    if type(p['num_cores']) is not int or not 1 <= p['num_cores'] <= 8: raise ValueError('num_cores must be integer 1..8')
    if not re.fullmatch(r'[A-Za-z_][A-Za-z0-9_.]*',p['cpu_config']): raise ValueError('Invalid Scala config class')
    if p['llc'] != 'ZhuJiang': raise ValueError('Only current Makefile LLC default ZhuJiang is audited')
    if p['issue'] != 'E.b': raise ValueError('Only current CHI issue E.b is audited')
    if p['clock_hz'] != 50000000 or p['rtc_hz'] != 1000000: raise ValueError('Clock changes require separate platform timing review')
    if not re.fullmatch(r'[1-9][0-9]*G',p['jvm_xmx']): raise ValueError('Invalid JVM memory limit')
    if p['cache_policy'] != 'inherit_cpu_config': raise ValueError('Cache changes must be implemented in an explicit Scala config first')
    if not re.fullmatch(r'[A-Za-z0-9_.-]+',p['isa_change_id']): raise ValueError('Invalid ISA change ID')
    if p['fpga_integration_verified'] is not False: raise ValueError('This planner cannot certify FPGA integration')
    if not Path(p['firtool']).is_file(): raise ValueError('Missing local firtool executable')
    repo=Path(p['generator_repo']); config=repo/'src/main/scala/top/Configs.scala'
    if not repo.is_absolute() or not (repo/'Makefile').is_file(): raise ValueError('Missing generator repository')
    if not re.search(r'\bclass\s+'+re.escape(p['cpu_config'].split('.')[-1])+r'\s*\(',config.read_text()): raise ValueError('Scala config class not found')
    return p

def fingerprint(repo):
    def git(*args): return subprocess.check_output(['git','-C',str(repo),*args],stderr=subprocess.DEVNULL)
    # Includes working-tree/staged diffs, submodule revisions and untracked source.
    state={'head':git('rev-parse','HEAD').decode().strip(),'tracked_diff_sha256':digest(git('diff','HEAD','--binary','--ignore-submodules=none')),'submodule_status_sha256':digest(git('submodule','status','--recursive'))}
    files=git('ls-files','--others','--exclude-standard','-z').split(b'\0');extra={}
    for b in files:
        if not b: continue
        name=b.decode();f=repo/name
        if f.suffix in {'.scala','.sc','.sbt','.yml','.yaml','.v','.sv','.h','.c','.cpp'} and f.is_file(): extra[name]=digest(f.read_bytes())
    state['untracked_source_sha256']=digest(json.dumps(extra,sort_keys=True).encode())
    nested={}
    for line in git('submodule','status','--recursive').decode().splitlines():
        fields=line[1:].split()
        if len(fields)<2: continue
        name=fields[1];child=repo/name
        if line.startswith('-'):
            nested[name]={'initialized':False};continue
        def childgit(*args): return subprocess.check_output(['git','-C',str(child),*args],stderr=subprocess.DEVNULL)
        changes={}
        for item in childgit('ls-files','--others','--exclude-standard','-z').split(b'\0'):
            if not item: continue
            rel=item.decode();f=child/rel
            if f.suffix in {'.scala','.sc','.sbt','.yml','.yaml','.v','.sv','.h','.c','.cpp'} and f.is_file(): changes[rel]=digest(f.read_bytes())
        nested[name]={'initialized':True,'head':childgit('rev-parse','HEAD').decode().strip(),'diff_sha256':digest(childgit('diff','HEAD','--binary')),'untracked_source_sha256':digest(json.dumps(changes,sort_keys=True).encode())}
    state['nested_repositories']=nested
    return state

def build_plan(p,state):
    identity={'profile':p,'generator':state,'firtool_sha256':digest(Path(p['firtool']).read_bytes())};key=digest(json.dumps(identity,sort_keys=True).encode())[:16]
    run=ROOT/'experiments/runs'/p['name']/key;repo=Path(p['generator_repo'])
    commands={}
    for stage,target in [('fpga_rtl','verilog'),('simulation_rtl','sim-verilog')]:
        args=['make','-B','-C',str(repo),target,'CONFIG='+p['cpu_config'],'NUM_CORES='+str(p['num_cores']),'ISSUE='+p['issue'],'LLC='+p['llc'],'FIRTOOL='+p['firtool'],'YAML_CONFIG=','L2_CACHE_SIZE=','L3_CACHE_SIZE=','XSTOP_PREFIX=','JVM_XMX='+p['jvm_xmx'],'BUILD_DIR='+str(run/'generated'/stage),'NOOP_HOME='+str(run/'generated'/stage)]
        commands[stage]=shlex.join(args)
    return {'identity':identity,'run_id':key,'run_directory':str(run),'commands_not_executed':commands,'expected_system_contract':{'hart_ids':list(range(p['num_cores'])),'reset_vectors':['0x10000000']*p['num_cores'],'cpu_frequency_hz':p['clock_hz'],'rtc_frequency_hz':p['rtc_hz'],'linux_smp_required':p['num_cores']>1},'fpga_build_allowed':False,'blockers':['Generated top ABI and per-hart reset/NMI/halt ports must be audited','Device tree CPU/CLINT/PLIC contexts, OpenSBI HSM and Linux SMP must match generated design','Generated RTL/memory files and boot artifacts must be isolated and fingerprinted','Vivado/UVHS timing and resource signoff required; no PDI is produced by this tool'],'notes':['Commands are plans only; no synthesis, RTL generation or FPGA access occurs','-B prevents stale make target reuse; Mill incremental cache remains shared: do not run generator jobs concurrently','isa_change_id is a record label, not an instruction implementation switch','Existing baseline PDI predates this provenance scheme; not claimed bit-identical']}

def main():
    a=argparse.ArgumentParser(description=__doc__);a.add_argument('action',choices=['list','check','plan']);a.add_argument('--profile');a.add_argument('--output',type=Path);v=a.parse_args()
    try:
        if v.action=='list':
            for f in sorted(PROFILE_DIR.glob('*.json')):
                p=validate(json.loads(f.read_text()));print(p['name'],str(p['num_cores'])+' cores',p['purpose'])
            return
        if not v.profile or not re.fullmatch(r'[a-z0-9][a-z0-9-]*',v.profile): raise ValueError('Use --profile NAME')
        p=validate(json.loads((PROFILE_DIR/(v.profile+'.json')).read_text()))
        if p['name'] != v.profile: raise ValueError('Name differs from filename')
        if v.action=='check':print('EXPERIMENT_PROFILE_CHECK_PASS',p['name']);return
        plan=build_plan(p,fingerprint(Path(p['generator_repo'])));text=json.dumps(plan,ensure_ascii=False,indent=2)+'\n'
        if v.output:
            dest=v.output.resolve()
            try: dest.relative_to((ROOT/'experiments/plans').resolve())
            except ValueError: raise ValueError('Plan output must be under experiments/plans')
            dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(text)
        print(text,end='')
    except (ValueError,OSError,subprocess.CalledProcessError) as e:a.error(str(e))
if __name__=='__main__': main()
