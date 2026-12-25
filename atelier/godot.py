from pathlib import Path
import subprocess,sys,os
engine=Path.home()/'Downloads/Godot_v4.3/Godot_v4.3-stable_win64.exe'
root=Path(__file__).resolve().parents[1]
(root/'livraison').mkdir(exist_ok=True)
os.environ['JAVA_HOME']=str(Path.home()/'Downloads/jdk-17.0.20.1+1')
os.environ['PATH']=os.environ['JAVA_HOME']+'/bin;'+os.environ['PATH']
result=subprocess.run([engine,*sys.argv[1:]],cwd=root/'jeu',capture_output=True)
sys.stdout.buffer.write(result.stdout+result.stderr)
sys.exit(result.returncode)
