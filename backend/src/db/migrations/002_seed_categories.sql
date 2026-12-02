-- ============================================================
-- SEED: CATEGORIES (materials + rentals)
-- ============================================================

-- Materials Categories
INSERT INTO categories (name, slug, type, icon, sort_order) VALUES
  ('Cement',         'cement',         'material', 'cement',       1),
  ('Steel & Rebar',  'steel',          'material', 'rebar',        2),
  ('Sand & Aggregate', 'aggregate',    'material', 'sand',         3),
  ('Blocks & Bricks', 'blocks',        'material', 'blocks',       4),
  ('Pipes & Fittings', 'pipes',        'material', 'pipe',         5),
  ('Electrical',     'electrical',     'material', 'bolt',         6),
  ('Paint & Finishes', 'paint',        'material', 'paint',        7),
  ('Tiles & Flooring', 'tiles',        'material', 'tiles',        8),
  ('Wood & Timber',  'wood',           'material', 'wood',         9),
  ('Tools & Hardware', 'tools',        'material', 'wrench',      10),
  ('Plumbing',       'plumbing',       'material', 'faucet',      11),
  ('Doors & Windows', 'doors-windows', 'material', 'door',        12);

-- Rental Categories
INSERT INTO categories (name, slug, type, icon, sort_order) VALUES
  ('Generators',      'generators',     'rental', 'power',         1),
  ('Concrete Mixers', 'mixers',         'rental', 'mixer',         2),
  ('Scaffolding',     'scaffolding',    'rental', 'scaffolding',   3),
  ('Vibrators',       'vibrators',      'rental', 'vibrate',       4),
  ('Compactors',      'compactors',     'rental', 'compact',       5),
  ('Excavators',      'excavators',     'rental', 'excavator',     6),
  ('Cranes',          'cranes',         'rental', 'crane',         7),
  ('Levelling Rods',  'levelling-rods', 'rental', 'rod',           8),
  ('Welding Equipment', 'welding',      'rental', 'welding',       9),
  ('Pumps',           'pumps',          'rental', 'pump',         10),
  ('Formwork',        'formwork',       'rental', 'formwork',     11),
  ('Hand Tools',      'hand-tools',     'rental', 'hammer',       12);
