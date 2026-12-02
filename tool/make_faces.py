#!/usr/bin/env python3
"""The cast's small pictures (game/textures/ui/<who>.png, 256 x 256): head
and shoulders cut from each one's own drawn picture (game/people/
pictures/<who>.png), so wherever the game shows a character small (the
faces on the home page, the day's end, the ID card, the stickers, the
recap) it is that character, not a drawn emoji face.

    python3 tool/make_faces.py [out_dir]
"""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', 'game')
CAST = ['rahim', 'monir', 'babu', 'julekha', 'ratul', 'kashem', 'haripada']
SIZE = 256
# How much of the figure's height the square takes: head and shoulders.
TAKE = 0.30


def face(path):
    im = Image.open(path).convert('RGBA')
    a = im.getchannel('A')
    box = a.point(lambda v: 255 if v > 40 else 0).getbbox()
    top, bottom = box[1], box[3]
    tall = bottom - top
    side = int(tall * TAKE)
    # The head's middle: where the figure is in its top tenth.
    head = a.crop((0, top, im.width, top + max(1, tall // 10))).point(lambda v: 255 if v > 40 else 0).getbbox()
    mid = (head[0] + head[2]) // 2 if head else im.width // 2
    left = mid - side // 2
    up = top - int(side * 0.06)
    out = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    out.paste(im.crop((left, up, left + side, up + side)), (0, 0))
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(GAME, 'textures', 'ui')
    for who in CAST:
        face(os.path.join(GAME, 'people', 'pictures', f'{who}.png')).save(os.path.join(out_dir, f'{who}.png'))
        print(who)


if __name__ == '__main__':
    main()
