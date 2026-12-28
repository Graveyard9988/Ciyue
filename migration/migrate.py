"""Run on a trusted computer with one USB-authorized Android device."""
import hashlib,json,subprocess,sys,sqlite3,os,re
from pathlib import Path
OLD="org.woheller69.ttsengine.ciyue"
NEW=OLD+".stable"
def adb(*args):
    return subprocess.check_output(["adb",*args],timeout=300)
def shell(*args):
    return adb("shell",*args).decode().strip()
def digest(p):
    h=hashlib.sha256()
    with p.open("rb") as f:
        for block in iter(lambda:f.read(65536),b""): h.update(block)
    return h.hexdigest()
def main():
    os.umask(0o077)
    if len(sys.argv)!=3:sys.exit("Usage: python migrate.py stable.apk NEW_BACKUP_DIRECTORY")
    apk,backup=map(Path,sys.argv[1:])
    if not apk.is_file():sys.exit("Missing signed stable APK")
    if shell("am","get-current-user")!="0":sys.exit("Use the primary Android profile")
    if NEW in shell("pm","list","packages",NEW):sys.exit("Existing stable installation left untouched")
    backup.mkdir(mode=0o700)
    shell("am","force-stop",OLD)
    for folder,pattern in [("databases",r"Languages\.db(-wal|-shm|-journal)?"),("shared_prefs",r"[a-zA-Z0-9_.-]+\.xml")]:
        (backup/folder).mkdir()
        for name in shell("run-as",OLD,"ls","-1",folder).splitlines():
            if re.fullmatch(pattern,name):
                path=folder+"/"+name
                (backup/path).write_bytes(adb("exec-out","run-as",OLD,"cat",path))
    db=backup/"databases/Languages.db"
    if not db.is_file():sys.exit("No voice database found")
    with sqlite3.connect(db.as_uri()+"?mode=ro" if db.is_absolute() else db.resolve().as_uri()+"?mode=ro",uri=True) as conn:
        if conn.execute("pragma integrity_check").fetchone()!=("ok",):sys.exit("Invalid source database")
        rows=conn.execute("select Language,Country,SpeakerID,Speed,Volume from Languages").fetchall()
    conn.close()
    if not rows:sys.exit("No voices installed")
    root="/sdcard/Android/data/"
    adb("pull",root+OLD+"/files",str(backup/"external"))
    for lang,country,*settings in rows:
        if not (backup/"external"/(lang+country)/"model.onnx").is_file():sys.exit("Missing model")
    files={p.relative_to(backup).as_posix():digest(p) for p in backup.rglob("*") if p.is_file()}
    manifest=backup/"manifest.json"
    manifest.write_text(json.dumps(files,sort_keys=True),encoding="utf8")
    print("Verified backup:",len(files),"files;",rows,flush=True)
    adb("install",str(apk))
    dest=root+NEW+"/files"
    stage=dest+"/.voice-import"
    shell("mkdir","-p",stage)
    try:
        adb("push",str(backup/"external")+"/.",dest+"/")
        for name in ["databases","shared_prefs","manifest.json"]:adb("push",str(backup/name),stage+"/")
        result=shell("am","instrument","-w","-e","digest",digest(manifest),NEW+"/com.k2fsa.sherpa.onnx.tts.engine.VoiceImport")
        if "migration=VERIFIED_"+str(len(files)) not in result:sys.exit(result)
        print(result)
    finally:
        shell("rm","-rf",stage)
    shell("am","force-stop",NEW)
    print("Select SherpaTTS (Stable) in Ciyue. The preview and backup are intact.")
if __name__=="__main__":main()
