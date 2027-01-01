"""Validated WoW Forever exports shared by the two offline catalog builders."""

import json

BUILDS = (
    '1.60.1.70862', '1.60.1.70888', '1.60.1.70938', '1.60.1.70959',
    '1.60.1.71037', '1.60.1.71091', '1.60.1.71139', '1.60.1.71309',
    '1.60.1.71346', '1.60.1.71427', '1.60.1.71542', '1.60.1.71619',
)
EG_REVISION = '28553bc23dd0e6e245090a4341e66953b2dea30f'


def read_export(inputs, build, dataset):
    path = inputs / f'{build}-{dataset}.json'
    data = json.loads(path.read_text(encoding='utf-8-sig'))
    meta = data['meta']
    kind, _, locale = dataset.partition('.')
    if (meta['product'] != 'wowf' or meta['clientBuild'] != build
            or meta['license'] != 'CC BY 4.0' or meta['dataset'] != kind
            or (locale and meta.get('locale') != locale)):
        raise ValueError(f'Unexpected WoW Forever dataset, build or language in {path.name}')
    return data


def npc_names(inputs):
    # Three Darnassus vendors are absent from these creature_details exports.
    # Their English names were verified against NorgannonDB 1.9 (see DATA_SOURCES.md).
    names = {4172: 'Anadyia', 4175: 'Vinasia', 4234: 'Andrus'}
    for build in BUILDS:
        creatures = read_export(inputs, build, 'creature_details.enUS')['creatures']
        for npc, row in creatures.items():
            if row.get('name'):
                names[int(npc)] = row['name']
    return names


def english_name(names, entity, kind):
    # Never substitute a raw observation in the player's client language.
    name = names.get(entity)
    if not name or not name.strip():
        raise ValueError(f'Missing English {kind} name for ID {entity}')
    return name
