"""Colour ramps of the house models: dark to light, warm shadows, cool tops, the same family as the hand-drawn icons."""
R=dict(
 TH='2e1a0f 52321b 7f5127 ab7433 cd9645 e3b766 f3d998',  # golden reed
 TG='291c14 463222 694e35 8d6e4b ac8c63 cbae84 e6d2ab',  # old grey reed
 RS='38322f 574e46 7c7164 a19482 c2b5a0 ddd2bc f3ebda',  # field stone, warm grey
 RL='37323a 554e58 797079 9c9498 bdb5b2 dad3cb f2ece2',  # field stone, lilac grey
 RH='46331f 6c4f2c 967242 bb9660 d8bb86 eedaae fcf2d6',  # honey stone
 MD='35251a 543b28 76563a 987350 b8936a d4b48a ead2ae',  # mud, clay joints
 PL='4a3524 755539 a07c53 c4a272 dfc495 f2deb8 fdf4dc',  # ochre mud plaster
 WW='544c4c 7f7571 aba096 cdc3b4 e6decf f7f2e7 ffffff',  # whitewash
 WD='271a16 412b20 604130 835c3c a67d50 c59e6c e2c596',  # timber
 OW='2b2522 453a32 63564a 857562 a6957e c6b79e e2d7c2',  # old grey timber
 EN='5a3a22 80572f a67c46 c9a264 e4c48a f6e2b6 fff4d8',  # cut ends
 BL='1c2e40 2a4760 3f6882 6190a6 8fb5c1 bfd7d8 e6f1ec',  # faded blue paint
 GR='1f3328 32503a 4e7253 769a70 a4be94 cfddbb eef4e0',  # faded green paint
 RD='3a1816 5e2820 863c2c ac583e ca7e5a e2a884 f5d6ba',  # faded red paint
 MO='28301a 444d24 63702e 85893f a9ac59 cbc784 e9e4b8',  # moss
 LF='1d3320 2c4f2a 427036 609348 86b45c b3d17c def0b0',  # leaves
 RP='4a3826 6e5638 967a50 b99c6c d6bf90 ecdcb6 faf2da',  # rope
 DK='17110f 1f1715 2a1f1b 3a2c25 4c3b30 5e4b3d 6e5a49',  # the dark inside
 TC='4a1e18 74301f 9e482a c4663a e08c56 f4b684 fddcb6',  # fired clay
 IR='26262c 3c3c44 56565e 777478 9c968e c2b9a8 e6dcc6',  # iron
 BN='5c5144 85775f ac9c7e cdbf9e e6dabd f6efda fffcf0',  # bone, horn, garlic
 HB='3a3a1e 56562a 787438 9c954e beb56c dcd394 f2ecc0',  # dried herbs
 FG='1e1420 34203a 523454 74506e 9a7690 c2a4b6 e6d4dc',  # figs, grapes
 SO='1e1a1a 302a28 47403c 645a53 857a6f a89c8e c8bcac',  # soot
)
NAMES=list(R)
RGB=[[tuple(int(c[i:i+2],16) for i in (0,2,4)) for c in R[k].split()] for k in NAMES]
if __name__=='__main__':
    assert all(len(r)==7 for r in RGB)
    with open('ramps.h','w') as f:
        f.write('#pragma once\nenum{'+','.join(NAMES)+',NRAMP};\nstatic const unsigned char RGB[NRAMP][7][3]={'+','.join('{'+','.join('{%d,%d,%d}'%c for c in r)+'}' for r in RGB)+'};\n')
    from PIL import Image; import numpy as np, os
    os.makedirs('build',exist_ok=True); Image.fromarray(np.array(RGB,np.uint8)).save('build/ramps.png')
