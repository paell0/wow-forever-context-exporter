"""Build the installable addon and verify local Markdown links."""
import re
import runpy
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'ForeverContext'
runpy.run_path(str(ROOT / 'scripts/build_locales.py'), run_name='__main__')
version = re.search(r'^## Version:\s*(\S+)', (ADDON / 'ForeverContext.toc').read_text(encoding='utf-8'), re.M)[1]

for doc in [ROOT / 'README.md', ROOT / 'CONTRIBUTING.md', *sorted((ROOT / 'docs').glob('*.md'))]:
    content = doc.read_text(encoding='utf-8')
    for target in re.findall(r'\]\(([^)]+)\)', content):
        if '://' not in target and not target.startswith('#'):
            assert (doc.parent / target.split('#')[0]).exists(), (doc, target)

dist = ROOT / 'dist'
dist.mkdir(exist_ok=True)
target = dist / f'ForeverContext-{version}.zip'
with ZipFile(target, 'w', ZIP_DEFLATED) as archive:
    for path in sorted(ADDON.iterdir()):
        if path.is_file():
            archive.write(path, f'ForeverContext/{path.name}')
    readme = (ROOT / 'README.md').read_bytes()
    readme = re.sub(rb'<!-- github-only:start -->.*?<!-- github-only:end -->\r?\n\r?\n', b'', readme, flags=re.S)
    if b'buymeacoffee.com' in readme.lower():
        raise ValueError('Remove sponsorship links from the packaged README')
    archive.writestr('ForeverContext/README.md', readme)
    archive.write(ROOT / 'CHANGELOG.md', 'ForeverContext/CHANGELOG.md')
    archive.write(ROOT / 'LICENSE', 'ForeverContext/LICENSE')
    archive.write(ROOT / 'LICENSE-MIT-v1.0.1.txt', 'ForeverContext/LICENSE-MIT-v1.0.1.txt')
    archive.write(ROOT / 'docs/ForeverContext.png', 'ForeverContext/docs/ForeverContext.png')
    for path in sorted((ROOT / 'docs').glob('*.md')):
        archive.write(path, f'ForeverContext/docs/{path.name}')
    archive.write(ROOT / 'CONTRIBUTING.md', 'ForeverContext/CONTRIBUTING.md')
with ZipFile(target) as archive:
    assert archive.testzip() is None
    assert 'ForeverContext/ForeverContext.toc' in archive.namelist()
print(target)
