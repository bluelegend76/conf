"""IPython extension: %hy / %%hy evaluate Hy in the user namespace."""
import hy
from IPython.core.magic import Magics, magics_class, line_cell_magic


@magics_class
class HyMagics(Magics):
    @line_cell_magic
    def hy(self, line, cell=None):
        ns = self.shell.user_ns
        return hy.eval(hy.read_many(cell if cell is not None else line), locals=ns, globals=ns)


def load_ipython_extension(ip):
    ip.register_magics(HyMagics)
