#!/usr/bin/env python3
#
# Copyright 2026 The Khronos Group Inc.
# SPDX-License-Identifier: Apache-2.0

"""Adds an entry for each extension under the extension appendices in the
Antora spec component navigation file.

Antora cannot evaluate conditionals in nav files, so the conditionals in the
generated '*_extension_appendices_toc.adoc' files are resolved here against
the attributes defined for the spec build.
"""

import argparse
import re
from pathlib import Path

# nav page name -> generated table of contents listing its extensions
APPENDICES = {
    'current_extensions_appendix': 'current_extension_appendices_toc',
    'provisional_extensions_appendix': 'provisional_extension_appendices_toc',
    'deprecated_extensions_appendix': 'deprecated_extension_appendices_toc',
}

ATTRIBUTE = re.compile(r'^:(\w+):')
CONDITION = re.compile(r'^(ifdef|ifndef)::([\w,+]+)\[\]$')
ENDIF = re.compile(r'^endif::[\w,+]*\[\]$')
EXTENSION = re.compile(r'^\s*\*\s+apiext:(\w+)')


def read_attributes(path):
    """Return the set of attribute names defined in an attribute file"""

    lines = path.read_text(encoding='utf-8').splitlines()
    return {m.group(1) for m in map(ATTRIBUTE.match, lines) if m}


def evaluate(directive, target, attributes):
    """Evaluate an asciidoctor ifdef/ifndef condition"""

    if '+' in target:
        defined = all(name in attributes for name in target.split('+'))
    else:
        defined = any(name in attributes for name in target.split(','))
    return defined if directive == 'ifdef' else not defined


def read_extensions(path, attributes):
    """Return the extension names a table of contents file includes"""

    names = []
    active = []
    for line in path.read_text(encoding='utf-8').splitlines():
        if match := CONDITION.match(line):
            active.append(evaluate(match.group(1), match.group(2), attributes))
        elif ENDIF.match(line):
            active.pop()
        elif match := EXTENSION.match(line):
            if all(active):
                names.append(match.group(1))
        elif line.strip() and not line.startswith('//'):
            raise ValueError(f'{path}: unrecognized line: {line}')
    return names


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('-nav', type=Path, required=True,
                        help='nav file to update in place')
    parser.add_argument('-attribs', type=Path, required=True,
                        help='generated spec attribute file')
    parser.add_argument('-metadir', type=Path, required=True,
                        help='directory containing the generated toc files')
    args = parser.parse_args()

    attributes = read_attributes(args.attribs)

    output = []
    remaining = dict(APPENDICES)
    for line in args.nav.read_text(encoding='utf-8').splitlines():
        output.append(line)
        for page, toc in APPENDICES.items():
            if line.startswith('* xref:') and line.endswith(f'/{page}.adoc[]'):
                target = line[len('* '):-len('[]')]
                names = read_extensions(args.metadir / f'{toc}.adoc',
                                        attributes)
                output.extend(f'** {target}#{name}[{name}]' for name in names)
                remaining.pop(page, None)

    if remaining:
        raise ValueError(f'{args.nav}: no entry for {", ".join(remaining)}')

    args.nav.write_text('\n'.join(output) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
