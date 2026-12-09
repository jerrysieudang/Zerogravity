"""Build the small diagnostic harness pinned to the current UI bytes."""
from pathlib import Path
import zlib

ROOT = Path(__file__).resolve().parent
bundle = (ROOT.parent / 'zerogravity-ui.lua').read_text(encoding='utf-8-sig')
canonical = bundle.replace('\r\n', '\n').replace('\r', '\n').rstrip() + '\n'
raw = canonical.encode('utf-8')
source = (ROOT / 'diagnostic.lua').read_text(encoding='utf-8')
source = source.replace('__EXPECTED_BYTES__', str(len(raw)))
source = source.replace('__EXPECTED_CHECKSUM__', str(zlib.adler32(raw)))
output = ROOT.parent / 'zerogravity-diagnostic.lua'
output.write_text(source, encoding='utf-8', newline='\n')
print(f'Diagnostic built ({output.stat().st_size} bytes). Expected UI {len(raw)} bytes.')
