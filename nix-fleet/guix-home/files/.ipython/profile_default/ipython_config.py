import os
import sys
from pygments.token import Name

# IPython 9 no longer puts ~/.ipython/extensions on sys.path itself.
sys.path.insert(0, os.path.expanduser("~/.ipython/extensions"))

c = get_config()  # noqa: F821  (provided by IPython)
c.InteractiveShellApp.extensions = ["hy_magic"]
c.TerminalInteractiveShell.highlighting_style_overrides = {Name.Variable: "#d8dee9"}

# Themes:
#   %colors gruvbox-dark
# gruvbox-dark
# lightbg
# linux
# neutral
# neutral:nt
# neutral:posix
# nocolor
# pride
# pride:l

