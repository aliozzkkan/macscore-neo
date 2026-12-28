# dmgbuild settings. Keep the Finder coordinates in sync with dmg-background.swift.
import os

app = defines['app']
name = os.path.basename(app)
files = [app]
symlinks = {'Applications': '/Applications'}
icon = os.path.join(app, 'Contents/Resources/Neo.icns')
background = os.path.join(os.path.dirname(app), 'background.png')
format = 'UDZO'
filesystem = 'HFS+'
window_rect = ((180, 160), (690, 428))
icon_locations = {name: (165, 185), 'Applications': (525, 185)}
icon_size = 128
text_size = 15
grid_spacing = 64
