"""Rebuild the models used in the three sanctuaries. See README.md."""
from importlib import import_module
from pathlib import Path
from tempfile import TemporaryDirectory
import argparse
import subprocess
import sys

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
SHARED = HERE.parent / 'market'
sys.path[:0] = [str(SHARED), str(HERE.parent / 'tavern')]
from surface import bake

GROUPS = {
    'birds': 'crow_body crow_face crow_feet crow_wing',
    'benchwork': 'sampler needle yarn boot',
    'harvest': 'strawhat scythe rake sheaf flax',
    'clothes': 'coat kirtle smith',
    'handwork': 'basket pail broom firewood pike drum crank drive',
    'workshop': 'anvil hammer tongs trestle saw cookfire paddle',
    'houses': 'tenement guildhall shell ironworks kiln burnt_oak ruin_heap trestle_gate guildsign',
    'camp': 'wagon vigil marquee board_stack supplies hurdles firepit logpile broth spoon',
    'abbey': 'priory',
    'mourning': 'mourning kerchief',
    'hospital': 'dressing splint crutch chest compress remedies apothecary',
    'fallen': 'veteran watchman levy outrider',
    'burial': 'shroud bier mound memorial waycross marker wreath tribute spade sexton_cap',
    'fortress': 'rampart bastion barbican portcullis brazier crest',
}
PIECES = {key: module for module, names in GROUPS.items() for key in names.split()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('pieces', nargs='*', help=', '.join(PIECES))
    parser.add_argument('--crowd', action='store_true', help='Only rebuild the distant residents')
    parser.add_argument('--draft', action='store_true', help='Skip ambient occlusion for a test fitting')
    args = parser.parse_args()
    crowd = ['godot', '--headless', '--path', PROJECT, '--script', HERE / 'crowd.gd']
    if args.crowd:
        if args.pieces or args.draft:
            parser.error('--crowd does not take a piece list or --draft')
        return subprocess.run(crowd, check=True)
    pieces = args.pieces or list(PIECES)
    if set(pieces) - set(PIECES):
        parser.error('unknown model, choose from ' + ', '.join(PIECES))
    with TemporaryDirectory() as temp:
        path = Path(temp)
        if not args.draft:
            subprocess.run(['g++', '-O3', '-std=c++17', '-fopenmp', SHARED / 'occlusion.cpp',
                            '-lembree4', '-o', path / 'occlusion'], check=True)
        bodies = [k for k in pieces if PIECES[k] == 'fallen']
        if bodies:
            from fallen import pose
            from functools import partial
            subprocess.run(['godot', '--headless', '--path', PROJECT, '--script', HERE / 'rest.gd',
                            '--', temp, *bodies], check=True)
        for key in pieces:
            builder = (partial(pose, folder=path, name=key) if key in bodies
                       else getattr(import_module(PIECES[key]), key))
            bake(path, key, builder, not args.draft)
        subprocess.run(['godot', '--headless', '--path', PROJECT, '--script', HERE / 'pack.gd',
                        '--', temp, *pieces], check=True)
        if 'mourning' in pieces:
            subprocess.run(crowd, check=True)


if __name__ == '__main__':
    main()
