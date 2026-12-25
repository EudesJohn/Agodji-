import subprocess,io,sys,time
from PIL import Image
from pathlib import Path
def adb(*args):return subprocess.check_output(['D:/android/sdk/platform-tools/adb.exe',*args])
def check():
    if not any(b'mCurrentFocus=' in l and b'bj.abomey.warrior/' in l for l in adb('shell','dumpsys','window').splitlines()):
        raise SystemExit('Jeu hors premier plan')
for action in sys.argv[1:]:
    check()
    if ',' in action:
        args=action.split(',')
        adb('shell','input','tap' if len(args)==2 else 'swipe',*args)
        time.sleep(.35)
    else:
        im=Image.open(io.BytesIO(adb('exec-out','screencap','-p')))
        check()
        print(action,im.size)
        im.thumbnail((1080,540))
        im.convert('RGB').save(Path(__file__).parent/(action+'.jpg'),quality=93)
