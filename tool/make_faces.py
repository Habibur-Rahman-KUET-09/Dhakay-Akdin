#!/usr/bin/env python3
"""The cast's small pictures (game/textures/ui/<who>.png, 256 x 256): head
and shoulders cut from each one's own drawn picture (game/people/
pictures/<who>.png), so wherever the game shows a character small (the
faces on the home page, the day's end, the ID card, the stickers, the
recap) it is that character, not a drawn emoji face.

    python3 tool/make_faces.py [out_dir]
    python3 tool/make_faces.py crowd   # the side characters, for the neighbours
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


# The side characters' pictures (tool/characters/ref/p_*_front.png, drawn on
# white): their faces for the neighbours' notebook (game/people/faces).
CROWD = ['p_office', 'p_student', 'p_schoolgirl', 'p_saree', 'p_hijab', 'p_elder', 'p_borka', 'p_worker',
         'p_grandma', 'p_trader', 'p_kid', 'p_police', 'p_driver', 'p_checker', 'p_man']
CROWD_SIZE = 192


def cut_white(im):
    """The white round a drawing made see-through: the near-white joined to
    the picture's edge (so white clothes inside the outline stay)."""
    from PIL import ImageDraw
    im = im.convert('RGB')
    mask = Image.new('L', im.size, 0)
    work = im.copy()
    for corner in [(0, 0), (im.width - 1, 0), (0, im.height - 1), (im.width - 1, im.height - 1)]:
        ImageDraw.floodfill(work, corner, (255, 0, 255), thresh=28)
    px = work.load()
    m = mask.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y] != (255, 0, 255):
                m[x, y] = 255
    out = im.convert('RGBA')
    out.putalpha(mask)
    return out


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(GAME, 'textures', 'ui')
    if out_dir != 'crowd':
        for who in CAST:
            face(os.path.join(GAME, 'people', 'pictures', f'{who}.png')).save(os.path.join(out_dir, f'{who}.png'))
            print(who)
        return
    # python3 tool/make_faces.py crowd
    dest = os.path.join(GAME, 'people', 'faces')
    os.makedirs(dest, exist_ok=True)
    for who in CROWD:
        src = os.path.join(HERE, 'characters', 'ref', f'{who}_front.png')
        cut = cut_white(Image.open(src))
        tmp = os.path.join(dest, f'{who}.png')
        cut.save(tmp)
        face(tmp).resize((CROWD_SIZE, CROWD_SIZE), Image.LANCZOS).save(tmp)
        print(who)


if __name__ == '__main__':
    main()
