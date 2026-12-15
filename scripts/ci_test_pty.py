import sys, runpy, pexpect, concurrent.futures
from pathlib import Path
spawn = pexpect.spawn
class PatientSpawn(spawn):
    def __init__(self,*args,**kwargs):
        super().__init__(*args,**kwargs)
        self.ptyproc.delayafterclose = .3
        self.ptyproc.delayafterterminate = 1.0
pexpect.spawn = PatientSpawn
original = concurrent.futures.ThreadPoolExecutor
class LimitedExecutor(original):
    def __init__(self,max_workers=None,*args,**kwargs):
        super().__init__(min(max_workers or 1,2),*args,**kwargs)
concurrent.futures.ThreadPoolExecutor = LimitedExecutor
suite, binary = sys.argv[1:3]
sys.argv = [suite,binary]
sys.path.insert(0,str(Path.cwd()/'test'))
runpy.run_path(suite,run_name='__main__')
