"""A little Pythonic sugar over pyshot (the Nim module)."""
from pyshot import *  # noqa: F401,F403  panel, disc, text, label, chime, ramp, ease_out, ...
import pyshot

W, H = 960.0, 540.0


def film(seconds):
    """Decorator: @film(7.0) on def draw(t) registers the film."""
    def register(draw):
        pyshot.film(seconds, draw)
        return draw
    return register
