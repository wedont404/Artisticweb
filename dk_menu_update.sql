-- ============================================================
-- DK Artistic Resto & Bar — full menu update (60 items, 12 categories)
-- Source: "Our Full Menu" PDF (artisticdk.wedont404.workers.dev)
-- Safe to re-run: uses IF NOT EXISTS + UPSERT on slug.
-- Does NOT touch orders or any other table.
-- Run in: Supabase Dashboard > SQL Editor
-- ============================================================

-- 1) Tables (skipped if you already have them) ---------------
create table if not exists public.menu_categories (
  id          bigint generated always as identity primary key,
  slug        text not null unique,
  name        text not null,
  sort_order  int  not null default 0,
  created_at  timestamptz not null default now()
);

create table if not exists public.menu_items (
  id            bigint generated always as identity primary key,
  category_id   bigint not null references public.menu_categories(id) on delete cascade,
  slug          text not null unique,
  name          text not null,
  description   text,
  price_rwf     int  not null check (price_rwf >= 0),
  is_available  boolean not null default true,
  sort_order    int  not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index if not exists menu_items_category_idx on public.menu_items(category_id, sort_order);

-- 2) Public read access (menu is public; writes stay locked) --
alter table public.menu_categories enable row level security;
alter table public.menu_items      enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where tablename='menu_categories' and policyname='menu_categories_public_read') then
    create policy menu_categories_public_read on public.menu_categories for select using (true);
  end if;
  if not exists (select 1 from pg_policies where tablename='menu_items' and policyname='menu_items_public_read') then
    create policy menu_items_public_read on public.menu_items for select using (true);
  end if;
end $$;

-- 3) Categories ----------------------------------------------
insert into public.menu_categories (slug, name, sort_order) values
  ('fish',            'Fish',                    1),
  ('brochettes',      'Brochettes',              2),
  ('sides',           'Accompaniments (Sides)',  3),
  ('spaghetti',       'Spaghetti',               4),
  ('pizzeria',        'Pizzeria',                5),
  ('lunch-barbecue',  'Lunch & Barbecue',        6),
  ('soups',           'Soups & Hot Dishes',      7),
  ('breakfast',       'Breakfast',               8),
  ('extra-breakfast', 'Extra Breakfast',         9),
  ('tea-coffee',      'Tea & Coffee',           10),
  ('burger-world',    'Burger World',           11),
  ('extra-taste',     'Extra Taste',            12)
on conflict (slug) do update
  set name = excluded.name,
      sort_order = excluded.sort_order;

-- 4) Items ----------------------------------------------------
with src (cat, slug, name, description, price, ord) as (values
  -- Fish
  ('fish','tilapia-with-accompaniments','Tilapia with Accompaniments','Whole tilapia, crisp and golden outside, soft and flaky within. Served with sides.',4500,1),
  ('fish','small-fish-petit-poisson','Small Fish (Petit Poisson)','Tiny fish fried until crunchy and eaten whole. Salty, crisp and hard to stop at one.',5000,2),
  ('fish','meuniere-fish','Meunière Fish','Fish fillet pan-fried in butter and finished with lemon and fresh parsley.',6000,3),

  -- Brochettes
  ('brochettes','beef-brochette','Beef Brochette','Tender beef cubes grilled on a skewer, juicy inside with a smoky char.',1500,1),
  ('brochettes','goat-meat-brochette','Goat Meat Brochette','Rich, savoury goat meat threaded on a skewer and grilled until lightly charred.',1500,2),
  ('brochettes','zingalo','Zingalo','A grill-house favourite, flame-grilled on the skewer and served hot.',2000,3),
  ('brochettes','chicken-brochette','Chicken Brochette','Juicy chicken pieces grilled on a skewer until golden and smoky.',2500,4),
  ('brochettes','igiti','Igiti','A hearty skewer, grilled over the flame and served piping hot.',3000,5),

  -- Accompaniments (Sides)
  ('sides','sweet-potatoes','Sweet Potatoes','Naturally sweet, soft and fluffy inside with caramelised edges.',700,1),
  ('sides','plantains','Plantains','Ripe plantains fried golden. Sweet, soft and perfect beside grilled meat.',400,2),
  ('sides','ugali-cassava-flour','Ugali (Cassava Flour)','Smooth, filling cassava-flour ugali, the classic partner for stews and skewers.',1000,3),
  ('sides','plain-french-fries','Plain French Fries','Classic fries, crisp outside and fluffy within, lightly salted.',1000,4),
  ('sides','sauteed-potatoes','Sautéed Potatoes','Potatoes sautéed until golden and crisp-edged, finished with herbs.',1000,5),

  -- Spaghetti
  ('spaghetti','spaghetti-bolognese','Spaghetti Bolognese','Spaghetti tossed in a rich minced-beef and tomato sauce.',4000,1),
  ('spaghetti','vegetarian-spaghetti','Vegetarian Spaghetti','Spaghetti with sautéed garden vegetables in a light tomato sauce.',3000,2),
  ('spaghetti','neapolitan-spaghetti','Neapolitan Spaghetti','The classic: spaghetti in a bright tomato sauce with garlic and basil.',3000,3),

  -- Pizzeria
  ('pizzeria','seasoned-pizza','Seasoned Pizza','Crisp-edged pizza with melted cheese and a blend of herbs and seasoning.',7000,1),
  ('pizzeria','chicken-pizza','Chicken Pizza','Tender chicken over a tomato base and bubbling cheese.',6000,2),
  ('pizzeria','margherita-pizza','Margherita Pizza','The classic: tomato sauce, melted cheese and fresh basil.',5000,3),
  ('pizzeria','mahozo-pizza','Mahozo Pizza','A house-style pizza loaded with toppings and baked until bubbling.',6000,4),
  ('pizzeria','vegetable-pizza','Vegetable Pizza','Garden vegetables over tomato sauce and melted cheese.',5000,5),

  -- Lunch & Barbecue
  ('lunch-barbecue','dish-of-the-day','Dish of the Day','Today''s freshly prepared plate. Ask your server what''s cooking.',3500,1),
  ('lunch-barbecue','french-fries','French Fries','A generous serving of golden fries, hot and crisp.',2500,2),
  ('lunch-barbecue','steak-with-mushrooms','Steak with Mushrooms','Tender steak topped with sautéed mushrooms in a savoury pan sauce.',6000,3),
  ('lunch-barbecue','steak-creamy-mushroom-sauce','Steak with Creamy Mushroom Sauce','Steak finished with a velvety cream and mushroom sauce.',7000,4),
  ('lunch-barbecue','grilled-steak-with-accompaniment','Grilled Steak (with Accompaniment)','Flame-grilled steak with a side accompaniment on the plate.',6000,5),
  ('lunch-barbecue','chicken-cordon-bleu','Chicken Cordon Bleu','Crisp breaded chicken wrapped around ham and melting cheese.',7000,6),
  ('lunch-barbecue','chicken-carbonnade','Chicken Carbonnade','Tender chicken in a rich, savoury house sauce.',5000,7),
  ('lunch-barbecue','grilled-whole-chicken','Grilled Whole Chicken','A whole chicken grilled golden and juicy. Made for sharing.',16000,8),
  ('lunch-barbecue','quarter-chicken','Quarter Chicken','A juicy quarter chicken, grilled golden with a smoky finish.',4000,9),
  ('lunch-barbecue','half-chicken','Half Chicken','Half a grilled chicken: golden skin, tender meat, generous portion.',8000,10),
  ('lunch-barbecue','lemon-chicken','Lemon Chicken','Chicken with a bright, zesty lemon finish.',1000,11),

  -- Soups & Hot Dishes
  ('soups','mushroom-soup','Mushroom Soup','Creamy, earthy mushroom soup, served piping hot.',3000,1),
  ('soups','chicken-soup','Chicken Soup','Comforting chicken broth with tender chicken and vegetables.',3000,2),
  ('soups','chinese-soup','Chinese Soup','A light, savoury Chinese-style broth with vegetables.',3000,3),
  ('soups','agatogo-soup','Agatogo Soup','Hearty Rwandan stew of green bananas simmered with tomato and vegetables.',3000,4),
  ('soups','boiled-meat-with-potatoes-bollo','Boiled Meat with Potatoes (Bollo)','Boiled meat served with potatoes in a light, savoury broth.',3000,5),

  -- Breakfast
  ('breakfast','chapati','Chapati','Soft, layered chapati, pan-cooked golden. Perfect with tea or a stew.',200,1),
  ('breakfast','mandazi','Mandazi','Light, lightly sweet East African doughnut, fried golden and fluffy.',200,2),
  ('breakfast','samosa','Samosa','Crisp triangular pastry packed with a spiced filling.',500,3),
  ('breakfast','special-samosa','Special Samosa','A loaded samosa with a generous spiced filling and extra crunch.',700,4),
  ('breakfast','rolled-samosa','Rolled Samosa','Spiced filling rolled in thin pastry and fried until shatteringly crisp.',300,5),
  ('breakfast','meatballs','Meatballs','Juicy seasoned meatballs, browned and served hot.',400,6),

  -- Extra Breakfast
  ('extra-breakfast','omelette','Omelette','Fluffy eggs folded and cooked golden. Simple and satisfying.',1500,1),
  ('extra-breakfast','special-omelette','Special Omelette','A loaded omelette with vegetables and extras folded in.',2500,2),
  ('extra-breakfast','rolex','Rolex','Eggs and fresh vegetables rolled in warm chapati, the beloved street-food wrap.',2000,3),
  ('extra-breakfast','spanish-omelette','Spanish Omelette','Thick, golden potato-and-egg tortilla, soft in the centre.',3000,4),

  -- Tea & Coffee
  ('tea-coffee','spiced-tea','Spiced Tea','Warm, aromatic tea brewed with fragrant spices.',2500,1),
  ('tea-coffee','ginger-tea','Ginger Tea','Hot tea with fresh ginger: soothing, with a gentle kick.',1500,2),
  ('tea-coffee','african-tea','African Tea','Rich, milky East African-style tea, warm and comforting.',2500,3),
  ('tea-coffee','african-coffee','African Coffee','Strong, aromatic coffee in the African tradition.',250,4),
  ('tea-coffee','cappuccino','Cappuccino','Espresso with steamed milk and a cloud of velvety foam.',3000,5),
  ('tea-coffee','iced-coffee','Iced Coffee','Chilled coffee over ice: smooth, cool and refreshing.',2000,6),

  -- Burger World
  ('burger-world','hamburger','Hamburger','Juicy beef patty with fresh lettuce and tomato in a toasted bun.',4000,1),
  ('burger-world','cheeseburger','Cheeseburger','Beef patty crowned with melted cheese in a toasted bun.',4000,2),
  ('burger-world','chicken-burger','Chicken Burger','Golden chicken fillet with crisp lettuce and sauce in a soft bun.',5000,3),

  -- Extra Taste
  ('extra-taste','dagoubar-sandwich','Dagoubar Sandwich','A hearty house sandwich, stacked high and toasted.',3500,1),
  ('extra-taste','club-sandwich','Club Sandwich','Triple-decker toasted sandwich layered with chicken, lettuce and tomato.',4000,2),
  ('extra-taste','cheese-croissant','Cheese Croissant','Buttery, flaky croissant filled with melted cheese.',2000,3),
  ('extra-taste','omelette-croissant','Omelette Croissant','Flaky croissant filled with a soft folded omelette.',1500,4)
)
insert into public.menu_items (category_id, slug, name, description, price_rwf, sort_order)
select c.id, s.slug, s.name, s.description, s.price, s.ord
from src s
join public.menu_categories c on c.slug = s.cat
on conflict (slug) do update
  set category_id = excluded.category_id,
      name        = excluded.name,
      description = excluded.description,
      price_rwf   = excluded.price_rwf,
      sort_order  = excluded.sort_order,
      updated_at  = now();

-- 5) Optional cleanup: hide any OLD items not on the new menu --
-- (hides instead of deleting, so past orders keep their references)
update public.menu_items
set is_available = false, updated_at = now()
where slug not in (
  'tilapia-with-accompaniments','small-fish-petit-poisson','meuniere-fish',
  'beef-brochette','goat-meat-brochette','zingalo','chicken-brochette','igiti',
  'sweet-potatoes','plantains','ugali-cassava-flour','plain-french-fries','sauteed-potatoes',
  'spaghetti-bolognese','vegetarian-spaghetti','neapolitan-spaghetti',
  'seasoned-pizza','chicken-pizza','margherita-pizza','mahozo-pizza','vegetable-pizza',
  'dish-of-the-day','french-fries','steak-with-mushrooms','steak-creamy-mushroom-sauce',
  'grilled-steak-with-accompaniment','chicken-cordon-bleu','chicken-carbonnade',
  'grilled-whole-chicken','quarter-chicken','half-chicken','lemon-chicken',
  'mushroom-soup','chicken-soup','chinese-soup','agatogo-soup','boiled-meat-with-potatoes-bollo',
  'chapati','mandazi','samosa','special-samosa','rolled-samosa','meatballs',
  'omelette','special-omelette','rolex','spanish-omelette',
  'spiced-tea','ginger-tea','african-tea','african-coffee','cappuccino','iced-coffee',
  'hamburger','cheeseburger','chicken-burger',
  'dagoubar-sandwich','club-sandwich','cheese-croissant','omelette-croissant'
);

-- 6) Quick check: should return 12 categories / 60 items ------
select
  (select count(*) from public.menu_categories) as categories,
  (select count(*) from public.menu_items where is_available) as available_items;
