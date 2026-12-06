from pathlib import Path
import argparse,subprocess
ROOT=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser()
parser.add_argument('--godot',default=r'C:/Users/isi08/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe')
args=parser.parse_args();temporary=[]
try:
    for race in ('human','elf'):
        target=ROOT/'art/native-production/native-staff'/('baseline_'+race+'.gd')
        assert not target.exists(),'Refusing to overwrite an existing baseline file'
        data=subprocess.check_output(['git','show','7abc5af:scripts/native_'+race+'_baker.gd'],cwd=ROOT)
        target.write_bytes(data);temporary.append(target)
    result=subprocess.run([args.godot,'--headless','--path',str(ROOT),'--script','art/native-production/verify_lantern_baseline.gd','--quit-after','600','--','--autotest'],cwd=ROOT,text=True,capture_output=True,timeout=120)
    print(result.stdout,end='');print(result.stderr,end='')
    assert result.returncode==0 and 'SCRIPT ERROR' not in result.stdout+result.stderr and 'ERROR:' not in result.stdout+result.stderr
    assert '48 human/elf existing fitted appearance sheets remain byte-identical' in result.stdout
finally:
    for path in temporary:path.unlink(missing_ok=True)
