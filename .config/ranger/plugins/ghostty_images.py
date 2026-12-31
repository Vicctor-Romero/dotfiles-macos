"""Image previews for ranger in Ghostty.

Ghostty draws images with the same protocol as the Kitty terminal, but the
"kitty" method of ranger 1.9.4 refuses to run unless TERM contains "kitty",
and it sends images through temporary files with a name Ghostty rejects.

This plugin replaces the "kitty" method with one that does not look at TERM
and sends the image, already scaled down, as PNG through the terminal itself.
Enable it in rc.conf:

    set preview_images true
    set preview_images_method kitty

Requires Pillow (brew install pillow).
"""

import base64
import fcntl
import io
import os
import select
import struct
import sys
import termios
import warnings

from ranger.ext.img_display import (
    ImageDisplayError,
    ImgDisplayUnsupportedException,
    KittyImageDisplayer,
    register_image_displayer,
    temporarily_moved_cursor,
)

# Size of each data chunk sent to the terminal (the protocol asks for 4096 or less)
CHUNK = 4096
# Seconds to wait for the terminal's reply before giving up
REPLY_TIMEOUT = 2.0


@register_image_displayer("kitty")
class GhosttyImageDisplayer(KittyImageDisplayer):
    """Kitty graphics protocol, with the image sent inline through the terminal."""

    def __init__(self):
        super(GhosttyImageDisplayer, self).__init__()
        self.image_module = None
        self.image_ops = None
        self.cell_w, self.cell_h = (0, 0)

    def _late_init(self):
        if os.environ.get('TMUX'):
            raise ImgDisplayUnsupportedException(
                'Image previews do not work inside tmux')

        try:
            from PIL import Image, ImageOps
        except ImportError:
            raise ImageDisplayError(
                'Image previews require Pillow: brew install pillow')
        self.image_module = Image
        self.image_ops = ImageOps

        # Ask the terminal whether it draws images, with a one-pixel image that
        # is not displayed (a=q). If it does not answer (Terminal.app, the
        # VS Code terminal...), ranger turns image previews off for the session
        # instead of waiting on every file.
        self.stdbout.write(
            self.protocol_start + b'a=q,i=1,f=24,s=1,v=1,t=d;AAAA' + self.protocol_end)
        self.stdbout.flush()
        if b'OK' not in self._read_reply():
            raise ImgDisplayUnsupportedException(
                'This terminal does not draw images; image previews turned off')

        # Size of one cell in pixels, to know how much fits in the pane
        try:
            ret = fcntl.ioctl(sys.stdout, termios.TIOCGWINSZ,
                              struct.pack('HHHH', 0, 0, 0, 0))
            rows, cols, x_px, y_px = struct.unpack('HHHH', ret)
        except (OSError, IOError):
            rows, cols, x_px, y_px = (0, 0, 0, 0)
        if rows and cols and x_px and y_px:
            self.cell_w, self.cell_h = x_px // cols, y_px // rows
        else:
            # The terminal does not report its pixel size: assume a typical cell
            self.cell_w, self.cell_h = 10, 20
        self.needs_late_init = False

    def draw(self, path, start_x, start_y, width, height):
        if self.needs_late_init:
            self._late_init()
        image_mod = self.image_module

        with warnings.catch_warnings():
            warnings.simplefilter('ignore', image_mod.DecompressionBombWarning)
            try:
                image = image_mod.open(path)
                # Phone photos store their rotation separately; apply it here
                image = self.image_ops.exif_transpose(image) or image
                box = (max(1, int(width) * self.cell_w),
                       max(1, int(height) * self.cell_h))
                resample = getattr(image_mod, 'Resampling', image_mod).LANCZOS
                image.thumbnail(box, resample)
                if image.mode not in ('RGB', 'RGBA'):
                    has_alpha = 'A' in image.mode or 'transparency' in image.info
                    image = image.convert('RGBA' if has_alpha else 'RGB')
                buf = io.BytesIO()
                image.save(buf, format='png', compress_level=1)
            except Exception as ex:  # pylint: disable=broad-except
                raise ImageDisplayError('Could not read the image: {}'.format(ex))

        payload = base64.standard_b64encode(buf.getvalue())
        self.image_id += 1
        # a=T: transmit and display; f=100: PNG; t=d: the data travels in the message
        header = 'a=T,i={},f=100,t=d'.format(self.image_id).encode('ascii')

        with temporarily_moved_cursor(int(start_y), int(start_x)):
            first = True
            while True:
                chunk, payload = payload[:CHUNK], payload[CHUNK:]
                more = b'1' if payload else b'0'
                # Only the first chunk carries the parameters; the rest carry just "m"
                keys = (header + b',m=' + more) if first else (b'm=' + more)
                self.stdbout.write(
                    self.protocol_start + keys + b';' + chunk + self.protocol_end)
                first = False
                if not payload:
                    break
        self.stdbout.flush()

        reply = self._read_reply()
        if b'OK' not in reply:
            self.image_id -= 1
            if not reply:
                raise ImageDisplayError('The terminal did not reply to the image')
            raise ImageDisplayError(
                'The terminal replied: {}'.format(reply.decode('ascii', 'replace')))

    def clear(self, start_x, start_y, width, height):
        if self.image_id < 1:
            return
        super(GhosttyImageDisplayer, self).clear(start_x, start_y, width, height)

    def _read_reply(self):
        """Read the terminal's reply to the last message, with a time limit.

        The reply looks like ESC _ G ... ESC \\. Anything that arrives before
        that marker (a key pressed in the meantime, for example) is dropped.
        """
        fd = sys.stdin.fileno()
        data = b''
        while True:
            ready, _, _ = select.select([fd], [], [], REPLY_TIMEOUT)
            if not ready:
                return b''
            byte = os.read(fd, 1)
            if not byte:
                return b''
            data += byte
            start = data.find(self.protocol_start)
            if start != -1 and data.endswith(self.protocol_end) \
                    and len(data) - start > len(self.protocol_start):
                return data[start:]
