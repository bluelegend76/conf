"""Line input for hy-mode: prompt_toolkit session (step 3: Hy colouring + auto-indent)."""
from prompt_toolkit import PromptSession
from prompt_toolkit.formatted_text import ANSI
from prompt_toolkit.lexers import PygmentsLexer
from prompt_toolkit.styles.pygments import style_from_pygments_cls
from pygments.lexers.lisp import HyLexer
from pygments.styles import get_style_by_name

# Any dark Pygments style works: nord, monokai, dracula, gruvbox-dark, one-dark ...
STYLE_NAME = "nord"

_PAIRS = {"(": ")", "[": "]", "{": "}"}


def indent_for(lines):
    """Spaces to pre-fill on the next line, given the lines typed so far.

    Finds the innermost unclosed bracket (ignoring strings and ;comments):
    '(' -> its column + 2 ; '[' or '{' -> its column + 1 ; nothing open -> 0.
    """
    stack = []                      # (bracket char, column)
    in_str = False
    for line in lines:
        col = 0
        esc = False
        while col < len(line):
            ch = line[col]
            if in_str:
                if esc:
                    esc = False
                elif ch == "\\":
                    esc = True
                elif ch == '"':
                    in_str = False
            elif ch == '"':
                in_str = True
            elif ch == ";":
                break               # comment runs to end of line
            elif ch in _PAIRS:
                stack.append((ch, col))
            elif ch in _PAIRS.values():
                if stack:
                    stack.pop()
            col += 1
    if not stack or in_str:
        return 0
    ch, col = stack[-1]
    return col + (2 if ch == "(" else 1)


def make_raw_input(repl):
    session = PromptSession(
        lexer=PygmentsLexer(HyLexer),
        style=style_from_pygments_cls(get_style_by_name(STYLE_NAME)),
    )

    def raw_input(prompt=""):
        # repl.buffer holds the lines of the unfinished form (empty for a new one)
        default = " " * indent_for(repl.buffer)
        # EOFError (Ctrl-D) and KeyboardInterrupt propagate to the REPL, as with input()
        return session.prompt(ANSI(prompt), default=default)

    return raw_input
