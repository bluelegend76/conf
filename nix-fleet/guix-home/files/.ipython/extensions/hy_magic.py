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

    # Colour %%hy cells as Hy (IPython's terminal lexer defaults to Python)
    try:
        from IPython.terminal import ptutils
        from prompt_toolkit.lexers import PygmentsLexer
        from pygments.lexers.lisp import HyLexer

        hy_lexer = PygmentsLexer(HyLexer)
        cls = ptutils.IPythonPTLexer
        if not getattr(cls, "_hy_patched", False):      # lexers built later
            orig_init = cls.__init__

            def patched_init(self, *args, **kwargs):
                orig_init(self, *args, **kwargs)
                self.magic_lexers["hy"] = hy_lexer

            cls.__init__ = patched_init
            cls._hy_patched = True
        ip.pt_app.lexer.magic_lexers["hy"] = hy_lexer   # the one that exists now
    except Exception as e:  # not a terminal IPython (e.g. a Jupyter kernel): skip
        import sys
        print("lexer patch skipped:", repr(e), file=sys.stderr)
