"""Draws the app icon (front-view helmet with an action cam on the chin mount) as SVG and renders
PNGs with headless Google Chrome. Run: python3 tool/make_icon.py, then flutter_launcher_icons and
flutter_native_splash (see README)."""
import pathlib, subprocess, tempfile

CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
OUT = pathlib.Path('assets/icon')
GRAPHITE, OFF_WHITE, INK, BODY, RED, WHITE = '#141415', '#EDEDED', '#171717', '#2A2A2D', '#E5484D', '#FFFFFF'

HELMET = 'M26 58 C26 36 39 22 54 22 C69 22 82 36 82 58 L82 70 C82 76 78 80 72 80 L36 80 C30 80 26 76 26 70 Z'


def svg(helmet, body, lens, dot, bg=None, view='0 0 108 108', mono=False):
    # Visor slot and a gap around the camera are cut out of the helmet, so the background shows
    # through and the camera reads as a separate object on any colour.
    cam = (f'<rect x="41" y="61" width="26" height="20" rx="4" fill="none" stroke="{body}" stroke-width="2.5"/>'
           f'<circle cx="51" cy="71" r="5" fill="{lens}"/>') if mono else (
           f'<rect x="40" y="60" width="28" height="22" rx="5" fill="{body}"/>'
           f'<circle cx="51" cy="71" r="6.5" fill="#0F0F10" stroke="{lens}" stroke-width="2.5"/>'
           f'<circle cx="62" cy="65" r="2.6" fill="{dot}"/>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" width="1024" height="1024">
  <defs><mask id="cut"><rect width="108" height="108" fill="#fff"/>
    <rect x="32" y="40" width="44" height="14" rx="7" fill="#000"/>
    <rect x="37" y="57" width="34" height="28" rx="8" fill="#000"/></mask></defs>
  {f'<rect x="-50" y="-50" width="208" height="208" fill="{bg}"/>' if bg else ''}
  <path d="{HELMET}" fill="{helmet}" mask="url(#cut)"/>
  {cam}
</svg>'''


VARIANTS = {
    'icon.png': svg(OFF_WHITE, BODY, OFF_WHITE, RED, bg=GRAPHITE, view='12 12 84 84'),  # legacy + iOS
    'icon_fg.png': svg(OFF_WHITE, BODY, OFF_WHITE, RED),        # adaptive foreground, inside 66 dp safe zone
    'icon_mono.png': svg(WHITE, WHITE, WHITE, WHITE, mono=True),  # Android 13 themed icon
    'splash_dark.png': svg(OFF_WHITE, BODY, OFF_WHITE, RED),
    'splash_light.png': svg(INK, BODY, OFF_WHITE, RED),
}

with tempfile.TemporaryDirectory() as tmp:
    for name, art in VARIANTS.items():
        page = pathlib.Path(tmp) / 'icon.html'
        page.write_text(f'<!doctype html><html><body style="margin:0;background:transparent">{art}</body></html>')
        subprocess.run([CHROME, '--headless=old', '--disable-gpu', '--hide-scrollbars',
                        '--default-background-color=00000000', '--window-size=1024,1024',
                        f'--screenshot={(OUT / name).resolve()}', page.as_uri()],
                       check=True, capture_output=True)
        print('wrote', OUT / name)
