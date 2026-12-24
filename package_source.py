from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
names=['README.md','TESTING.md','pubspec.yaml','pubspec.lock','l10n.yaml','analysis_options.yaml','.metadata','.gitignore','.github/workflows/ios.yml']
for folder in ['android','ios','lib','assets','test','integration_test','tool']:
    for p in Path(folder).rglob('*'):
        if not p.is_file() or any(part in ('.gradle','.kotlin','build','Pods','ephemeral','.symlinks','xcuserdata') for part in p.parts): continue
        if p.name in ('local.properties','Generated.xcconfig','flutter_export_environment.sh','GeneratedPluginRegistrant.java','GeneratedPluginRegistrant.h','GeneratedPluginRegistrant.m') or p.suffix=='.iml': continue
        names.append(p.as_posix())
with ZipFile('Class-Register-source.zip','w',ZIP_DEFLATED) as z:
    for name in sorted(names): z.write(name,'Class-Register/'+name)
with ZipFile('Class-Register-source.zip') as z:
    assert not z.testzip()
    for name in z.namelist():
        assert b'C:\\Users\\user' not in z.read(name),name
    print(len(names),'files',Path('Class-Register-source.zip').stat().st_size,'bytes')
