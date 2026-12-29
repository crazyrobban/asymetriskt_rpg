"""Rebuild the Highhaven tavern assets, never needed by the running game."""
import argparse
from importlib import import_module
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import sys

TOOLS = Path(__file__).resolve().parent
PROJECT = TOOLS.parents[1]
SHARED = TOOLS.parent/'market'
sys.path.insert(0, str(SHARED))
from surface import bake

PIECES = {
    'facade': 'inn',
    'hall': 'inn',
    'rafters': 'inn',
    'door': 'inn',
    'mantel': 'inn',
    'hearth': 'inn',
    'bar': 'taproom',
    'shelves': 'taproom',
    'chair': 'taproom',
    'table': 'taproom',
    'supper': 'taproom',
    'game': 'taproom',
    'chandelier': 'taproom',
    'stein': 'taproom',
    'bartender': 'dress',
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('pieces', nargs='*', help=', '.join(PIECES))
    parser.add_argument('--draft', action='store_true', help='Omit occlusion for fitting only')
    args = parser.parse_args()
    pieces = args.pieces or list(PIECES)
    if set(pieces) - set(PIECES):
        parser.error('unknown piece in ' + ', '.join(sorted(set(pieces) - set(PIECES))))
    with TemporaryDirectory() as path:
        folder = Path(path)
        if not args.draft:
            subprocess.run(['g++', '-O3', '-std=c++17', '-fopenmp', SHARED/'occlusion.cpp',
                            '-lembree4', '-o', folder/'occlusion'], check=True)
        for name in pieces:
            bake(folder, name, getattr(import_module(PIECES[name]), name), not args.draft)
        subprocess.run(['godot', '--headless', '--path', PROJECT, '--script', TOOLS/'pack.gd',
                        '--', folder, *pieces], check=True)


if __name__ == '__main__':
    main()
