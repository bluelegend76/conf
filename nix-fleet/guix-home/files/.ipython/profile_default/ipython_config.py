import os
import sys

# IPython 9 no longer puts ~/.ipython/extensions on sys.path itself.
sys.path.insert(0, os.path.expanduser("~/.ipython/extensions"))

c = get_config()  # noqa: F821  (provided by IPython)
c.InteractiveShellApp.extensions = ["hy_magic"]
