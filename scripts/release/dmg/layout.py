"""Finder layout in points, measured from the top left of Island@2x.png."""

import os

format = "UDZO"
app = defines["app"]
files = [app]
symlinks = {"Applications": "/Applications"}
icon = os.path.join(app, "Contents", "Resources", "Island.icns")
background = defines["background"]
# The 460 pt design leaves 44 pt of extra sky-free foreground for shorter title bars.
window_rect = ((180, 140), (720, 528))
icon_size = 112
text_size = 13
icon_locations = {"SirinIsland.app": (187, 190), "Applications": (533, 190)}
