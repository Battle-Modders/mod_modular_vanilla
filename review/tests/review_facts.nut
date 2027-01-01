// Facts that are logged the same way with and without Modular Vanilla (MV), so that two runs can be compared line by line.
// Baseline: the same file in tests\vanilla_baseline\tests\, which has no hooks. Both runs with --isolated (MSU and Modern Hooks only).
// Nothing here asserts vanilla behavior: compare the FACT lines with tools\compare_facts.py.

local function fact( _text )
{
	::logInfo("[BBTEST] FACT " + _text);
}

local function facts( _name, _list )
{
	local line = "";
	local n = 0;
	foreach (i, e in _list)
	{
		line += (line == "" ? "" : " ") + e;
		if (i % 20 == 19 || i == _list.len() - 1)
		{
			fact(_name + " #" + n + ": " + line);
			line = "";
			n++;
		}
	}
}

local function equip( _actor, _item )
{
	local items = _actor.getItems();
	foreach (slot in [::Const.ItemSlot.Mainhand, ::Const.ItemSlot.Offhand])
	{
		local old = items.getItemAtSlot(slot);
		if (old != null && old != -1)
			items.unequip(old);
	}
	return items.equip(_item);
}

local function strip( _actor )
{
	foreach (slot in [::Const.ItemSlot.Mainhand, ::Const.ItemSlot.Offhand, ::Const.ItemSlot.Head, ::Const.ItemSlot.Body, ::Const.ItemSlot.Ammo, ::Const.ItemSlot.Accessory])
	{
		local old = _actor.getItems().getItemAtSlot(slot);
		if (old != null && old != -1)
			_actor.getItems().unequip(old);
	}
}

// Same starting state for every iteration
local function reset( _actor, _hitpoints, _armor )
{
	local b = _actor.getBaseProperties();
	b.Hitpoints = _hitpoints;
	b.Armor = [_armor, _armor];
	b.ArmorMax = [_armor, _armor];
	_actor.getSkills().removeByType(::Const.SkillType.Injury);
	_actor.getSkills().removeByType(::Const.SkillType.DamageOverTime);
	_actor.setMoraleState(::Const.MoraleState.Steady);
	_actor.getSkills().update();
	_actor.m.Hitpoints = _hitpoints;
	_actor.m.Fatigue = 0;
	local shield = _actor.getItems().getItemAtSlot(::Const.ItemSlot.Offhand);
	if (shield != null && shield != -1 && shield.isItemType(::Const.Items.ItemType.Shield))
		shield.setCondition(shield.getConditionMax());
}

local function injuries( _actor )
{
	local ret = "";
	foreach (s in _actor.getSkills().getAllSkillsOfType(::Const.SkillType.Injury))
		ret += "+" + s.getID();
	return ret;
}

local function describe( _actor )
{
	local b = _actor.getBaseProperties();
	return _actor.getHitpoints() + "/" + ::Math.floor(b.Armor[0] * 100) + "/" + ::Math.floor(b.Armor[1] * 100) + "/" + _actor.getFatigue() + "/" + _actor.getMoraleState() + injuries(_actor);
}

local used = [];

// An empty tile whose surroundings up to _radius are empty and level, away from the ones returned before
local function findRoom( _radius )
{
	local size = ::Tactical.getMapSize();
	for (local x = _radius + 2; x < size.X - _radius - 2; x++)
	{
		for (local y = _radius + 2; y < size.Y - _radius - 2; y++)
		{
			local center = ::Tactical.getTileSquare(x, y);
			local ok = center.IsEmpty;
			foreach (u in used)
			{
				if (ok && u.getDistanceTo(center) < _radius * 2 + 2)
					ok = false;
			}
			for (local dx = -_radius; ok && dx <= _radius; dx++)
			{
				for (local dy = -_radius; ok && dy <= _radius; dy++)
				{
					local t = ::Tactical.getTileSquare(x + dx, y + dy);
					if (t.getDistanceTo(center) <= _radius && (!t.IsEmpty || t.Level != center.Level))
						ok = false;
				}
			}
			if (ok)
			{
				used.push(center);
				return center;
			}
		}
	}
	::BBTest.fail("no room of radius " + _radius);
}

// An empty tile followed by _length empty tiles of the same level in direction 0, with no unit within 2 tiles of that line
local function findLine( _length )
{
	local size = ::Tactical.getMapSize();
	local units = [];
	foreach (side in ["player", "allies", "enemies"])
		units.extend(::BBTest.getUnits(side));
	for (local x = 2; x < size.X - 2; x++)
	{
		for (local y = 2; y < size.Y - 2; y++)
		{
			local start = ::Tactical.getTileSquare(x, y);
			local t = start;
			local ok = t.IsEmpty;
			for (local i = 0; ok && i <= _length; i++)
			{
				if (i != 0)
				{
					if (!t.hasNextTile(0))
					{
						ok = false;
						break;
					}
					t = t.getNextTile(0);
				}
				ok = t.IsEmpty && t.Level == start.Level;
				foreach (u in units)
				{
					if (ok && u.getTile().getDistanceTo(t) <= 2)
						ok = false;
				}
			}
			if (ok)
				return start;
		}
	}
	::BBTest.fail("no free line of length " + _length);
}

local function foe( _tile )
{
	local e = ::BBTest.spawnEntity("scripts/entity/tactical/enemies/bandit_thug", _tile);
	strip(e);
	return e;
}

local function arrived()
{
	return ::BBTest.waitUntil(@() !::Tactical.getNavigator().IsTravelling, 5000, "the movement to end");
}

// Collects the lines of the combat log between startLog and stopLog. Tactical.EventLog is a WeakTableRef, so its target is patched.
// These are helpers because functions inside a test generator can't read its locals.
local function startLog()
{
	local log = ::Tactical.EventLog.get();
	local lines = [];
	local saved = {};
	local push = function( _text ) { lines.push(_text); };
	foreach (k in ["logEx", "log"])
	{
		if (log.rawin(k))
			saved[k] <- log.rawget(k);
		log[k] <- push;
	}
	return { Log = log, Saved = saved, Lines = lines };
}

local function stopLog( _state )
{
	foreach (k in ["logEx", "log"])
	{
		if (k in _state.Saved)
			_state.Log[k] <- _state.Saved[k];
		else
			delete _state.Log[k];
	}
	return _state.Lines;
}

local function attackLogged( _skill, _user, _target, _allowDiversion = true )
{
	local state = startLog();
	local hit = _skill.attackEntity(_user, _target, _allowDiversion);
	return { Hit = hit, Lines = stopLog(state) };
}

local function chanceIn( _lines )
{
	foreach (l in _lines)
	{
		local i = l.find("(Chance: ");
		if (i != null)
			return l.slice(i + 9, l.find(",", i));
	}
	return "none";
}

local masteries = ["IsFleetfooted", "IsSpecializedInBows", "IsSpecializedInCrossbows", "IsSpecializedInThrowing", "IsSpecializedInSwords", "IsSpecializedInCleavers", "IsSpecializedInMaces", "IsSpecializedInHammers", "IsSpecializedInAxes", "IsSpecializedInFlails", "IsSpecializedInSpears", "IsSpecializedInPolearms", "IsSpecializedInDaggers", "IsSpecializedInShields"];

local function logCosts( _bro, _label )
{
	local lines = [];
	foreach (s in _bro.getSkills().m.Skills)
	{
		if (!s.isActive() || s.isGarbage())
			continue;
		local direct = ::Math.round(s.m.DirectDamageMult * 1000);
		lines.push(format("%s AP%i F%i R%i-%i D%i", s.getID(), s.m.ActionPointCost, ::Math.round(s.m.FatigueCost * s.m.FatigueCostMult * 100).tointeger(), s.m.MinRange, s.m.MaxRange, direct.tointeger()));
	}
	lines.sort();
	foreach (l in lines)
		fact("cost " + _label + " " + l);
}

local tactical = { Phase = ::BBTest.Phase.Tactical, FreshBattle = true };

// All 81 converted onAfterUpdate functions, as far as an item or perk gives the skill
::BBTest.add("facts costs of item skills", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	strip(bro);
	local files = [];
	foreach (folder in ["scripts/items/weapons", "scripts/items/shields", "scripts/items/tools"])
	{
		foreach (f in ::IO.enumerateFiles(folder))
		{
			local name = split(f, "/").top();
			if (["weapon", "named_weapon", "shield", "named_shield"].find(name) == null)
				files.push(f);
		}
	}
	files.sort();
	local b = bro.getBaseProperties();
	foreach (f in files)
	{
		::Math.seedRandom(7);
		local item = ::new(f);
		if (!("m" in item) || !item.isItemType(::Const.Items.ItemType.Weapon) && !item.isItemType(::Const.Items.ItemType.Shield) && !item.isItemType(::Const.Items.ItemType.Tool))
			continue;
		if (item.isItemType(::Const.Items.ItemType.Named) && "FatigueOnSkillUse" in item.m)
			item.m.FatigueOnSkillUse = 0;
		if (!equip(bro, item))
			continue;
		foreach (on in [false, true])
		{
			foreach (m in masteries)
				b[m] = on;
			bro.getSkills().update();
			bro.getSkills().update();	// a second update shows changes that add up
			logCosts(bro, f + (on ? " mastery" : " none"));
		}
		foreach (m in masteries)
			b[m] = false;
	}
	strip(bro);
}, tactical);

::BBTest.add("facts costs of footwork and rotation", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	strip(bro);
	bro.getSkills().add(::new("scripts/skills/perks/perk_footwork"));
	bro.getSkills().add(::new("scripts/skills/perks/perk_rotation"));
	bro.getSkills().update();
	logCosts(bro, "footwork without potion");
	bro.getSkills().add(::new("scripts/skills/effects/goblin_grunt_potion_effect"));
	bro.getSkills().update();
	logCosts(bro, "footwork with potion");
	bro.getSkills().removeByID("effects.goblin_grunt_potion");
}, tactical);

// G1-2: small fractions of the fatigue cost
::BBTest.add("facts fatigue rounding", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	equip(bro, ::new("scripts/items/weapons/arming_sword"));
	local skill = bro.getSkills().getAttackOfOpportunity();
	local list = [];
	foreach (mult in [1.0, 0.75, 0.6375, 0.6, 0.5, 0.675, 0.72, 1.25, 0.9])
	{
		for (local cost = 5; cost <= 30; cost++)
		{
			skill.m.FatigueCost = cost;
			skill.m.FatigueCostMult = mult;
			list.push(cost + "x" + mult + "=" + skill.getFatigueCost());
		}
	}
	facts("fatigue cost", list);
	strip(bro);
}, tactical);

::BBTest.add("facts melee attacks", function() {
	local center = findRoom(2);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0));
	enemy.getItems().equip(::new("scripts/items/shields/wooden_shield"));
	foreach (script in ["arming_sword", "hand_axe", "morning_star", "flail", "dagger", "boar_spear"])
	{
		equip(bro, ::new("scripts/items/weapons/" + script));
		local skill = bro.getSkills().getAttackOfOpportunity();
		local list = [];
		for (local i = 0; i < 100; i++)
		{
			reset(enemy, 1000, 30);
			bro.setMoraleState(::Const.MoraleState.Steady);
			bro.setFatigue(0);
			::Math.seedRandom(1000 + i);
			local hit = skill.attackEntity(bro, enemy);
			list.push((hit ? "H" : "M") + describe(enemy));
		}
		facts("melee " + script, list);
	}
	enemy.kill();
	strip(bro);
}, tactical);

local function damageCase( _i )
{
	local h = clone ::Const.Tactical.HitInfo;
	h.DamageRegular = ::Math.rand(1, 40);
	h.DamageArmor = ::Math.rand(1, 40);
	h.DamageDirect = ::Math.rand(0, 10) * 0.1;
	h.DamageFatigue = ::Math.rand(0, 10);
	h.DamageMinimum = _i % 5 == 0 ? 10 : 0;
	h.BodyPart = _i % 3 == 0 ? ::Const.BodyPart.Head : ::Const.BodyPart.Body;
	h.BodyDamageMult = _i % 3 == 0 ? 1.5 : 1.0;
	h.FatalityChanceMult = 1.0;
	h.Injuries = _i % 3 == 0 ? ::Const.Injury.CuttingHead : ::Const.Injury.CuttingBody;
	h.InjuryThresholdMult = 1.0;
	return h;
}

::BBTest.add("facts damage received", function() {
	local center = findRoom(2);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0));
	equip(bro, ::new("scripts/items/weapons/arming_sword"));
	local skill = bro.getSkills().getAttackOfOpportunity();
	local b = enemy.getBaseProperties();
	foreach (variant in ["plain", "reduced"])
	{
		if (variant == "reduced")
		{
			b.DamageRegularReduction = 3;
			b.DamageArmorReduction = 2;
			b.DamageReceivedTotalMult = 0.8;
			b.DamageReceivedMeleeMult = 1.3;
			b.DamageReceivedRegularMult = 0.9;
			b.DamageReceivedArmorMult = 1.2;
			b.DamageReceivedDirectMult = 0.7;
			b.FatigueReceivedPerHitMult = 1.5;
			b.ArmorMult = [0.8, 1.2];
		}
		local list = [];
		for (local i = 0; i < 300; i++)
		{
			reset(enemy, 100, i % 4 * 10);
			::Math.seedRandom(5000 + i);
			local h = damageCase(i);
			local ret = enemy.onDamageReceived(bro, i % 7 == 0 ? null : skill, h);
			list.push(ret + ":" + ::Math.floor(h.DamageInflictedArmor * 100) + ":" + describe(enemy));
		}
		facts("damage " + variant, list);
	}
	enemy.kill();
	strip(bro);
}, tactical);

::BBTest.add("facts damage to the lindwurm tail", function() {
	local center = findRoom(3);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local head = ::Tactical.spawnEntity("scripts/entity/tactical/enemies/lindwurm", center.getNextTile(0).Coords.X, center.getNextTile(0).Coords.Y);
	head.setFaction(::Const.Faction.Enemy);
	local tail = head.getTail();
	::BBTest.assert(tail != null, "no tail");
	foreach (part in [::Const.BodyPart.Body, ::Const.BodyPart.Head])
	{
		local h = clone ::Const.Tactical.HitInfo;
		h.DamageRegular = 100;
		h.DamageArmor = 0;
		h.DamageDirect = 1.0;
		h.BodyPart = part;
		h.BodyDamageMult = part == ::Const.BodyPart.Head ? 1.5 : 1.0;
		h.FatalityChanceMult = 0.0;
		local before = head.getHitpoints();
		tail.onDamageReceived(bro, null, h);
		fact("tail rolled part " + part + ": lost " + (before - head.getHitpoints()));
		head.m.Hitpoints = head.getHitpointsMax();
	}
	// A hit on the tail that makes the Lindwurm flee
	head.getBaseProperties().Bravery = -500;
	head.getSkills().update();
	head.setMoraleState(::Const.MoraleState.Breaking);
	tail.setMoraleState(::Const.MoraleState.Breaking);
	head.getSkills().update();
	tail.getSkills().update();
	local before = tail.isExertingZoneOfControl();
	for (local i = 0; i < 20 && head.getMoraleState() != ::Const.MoraleState.Fleeing; i++)
	{
		local h = clone ::Const.Tactical.HitInfo;
		h.DamageRegular = 30;
		h.DamageDirect = 1.0;
		h.BodyPart = ::Const.BodyPart.Body;
		tail.onDamageReceived(bro, null, h);
	}
	fact("tail flees: head morale " + head.getMoraleState() + ", tail morale " + tail.getMoraleState() + ", tail zone of control before " + before + ", after " + tail.isExertingZoneOfControl() + ", head " + head.isExertingZoneOfControl());
	head.kill();
	yield ::BBTest.waitMs(1000);
}, tactical);

::BBTest.add("facts morale checks", function() {
	local center = findRoom(2);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0));
	local ally = foe(center.getNextTile(0).getNextTile(0));
	foreach (reroll in [0, 40])
	{
		enemy.getBaseProperties().RerollMoraleChance = reroll;
		foreach (change in [-1, 0, 1, -2])
		{
			local list = [];
			for (local i = 0; i < 150; i++)
			{
				enemy.setMoraleState(i % 2 == 0 ? ::Const.MoraleState.Wavering : ::Const.MoraleState.Steady);
				ally.setMoraleState(::Const.MoraleState.Steady);
				enemy.getSkills().update();
				::Math.seedRandom(9000 + i);
				local ret = enemy.checkMorale(change, i % 40 - 20, i % 3);
				list.push((ret ? "T" : "F") + enemy.getMoraleState() + ally.getMoraleState());
			}
			facts("morale reroll " + reroll + " change " + change, list);
		}
	}
	enemy.kill();
	ally.kill();
}, tactical);

::BBTest.add("facts knocked back into fleeing", function() {
	local center = findRoom(3);
	local bros = ::BBTest.getPlayerBros();
	yield ::BBTest.placeAt(bros[0], center);
	yield arrived();
	yield ::BBTest.placeAt(bros[1], center.getNextTile(1));
	yield arrived();
	foreach (b in [bros[0], bros[1]])
		equip(b, ::new("scripts/items/weapons/arming_sword"));
	// next to both bros
	local to = null;
	for (local i = 0; i < 6; i++)
	{
		local t = center.getNextTile(i);
		if (t.IsEmpty && t.getDistanceTo(center.getNextTile(1)) == 1)
			to = t;
	}
	local enemy = foe(::BBTest.findEmptyTileNear(center, 3) == null ? center : ::Tactical.getTileSquare(center.SquareCoords.X - 3, center.SquareCoords.Y));
	enemy.getItems().equip(::new("scripts/items/weapons/dagger"));
	enemy.getBaseProperties().Bravery = -500;
	enemy.getSkills().update();
	enemy.setMoraleState(::Const.MoraleState.Breaking);
	enemy.m.MaxEnemiesThisTurn = 0;
	enemy.getSkills().update();
	local before = enemy.isExertingZoneOfControl();
	enemy.setCurrentMovementType(::Const.Tactical.MovementType.Involuntary);
	::Tactical.getNavigator().teleport(enemy, to, null, null, true);
	yield ::BBTest.waitUntil(@(c) !::Tactical.getNavigator().IsTravelling && c.Enemy.getTile().isSameTileAs(c.To), 5000, "the push", { Enemy = enemy, To = to });
	fact("push: morale " + enemy.getMoraleState() + ", zone of control before " + before + ", after " + enemy.isExertingZoneOfControl() + ", zones next to the bro " + center.getZoneOfControlCountOtherThan(bros[0].getAlliedFactions()));
	enemy.kill();
}, tactical);

local function giveBow( _bro )
{
	strip(_bro);
	_bro.getItems().equip(::new("scripts/items/weapons/short_bow"));
	_bro.getItems().equip(::new("scripts/items/ammo/quiver_of_arrows"));
	return _bro.getSkills().getSkillByID("actives.quick_shot");
}

::BBTest.add("facts ranged attacks and diversion", function() {
	local center = findLine(4);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local skill = giveBow(bro);
	local b = bro.getBaseProperties();
	local tile = center;
	for (local i = 0; i < 4; i++)
		tile = tile.getNextTile(0);
	local enemy = foe(tile);
	reset(enemy, 5000, 0);
	enemy.m.MoraleState = ::Const.MoraleState.Ignore;
	foreach (raw in [60, 300])
	{
		b.RangedSkill = raw;
		bro.getSkills().update();
		foreach (allow in [true, false])
		{
			local list = [];
			for (local i = 0; i < 40; i++)
			{
				::Math.seedRandom(3000 + i);
				local r = attackLogged(skill, bro, enemy, allow);
				list.push((r.Hit ? "H" : "M") + chanceIn(r.Lines));
			}
			facts("ranged skill " + raw + " diversion allowed " + allow, list);
			yield ::BBTest.waitMs(1500);
		}
	}
	b.RangedSkill = 60;
	b.HitChanceOnDiversion = 40;
	bro.getSkills().update();
	local lines = attackLogged(skill, bro, enemy, false).Lines;
	fact("HitChanceOnDiversion +40 on a diverted shot: chance " + chanceIn(lines) + ", shown " + skill.getHitchance(enemy));
	b.HitChanceOnDiversion = -15;
	b.RangedSkill = -200;
	bro.getSkills().update();
	lines = attackLogged(skill, bro, enemy).Lines;
	fact("ranged skill -200: chance in the log " + chanceIn(lines));
	yield ::BBTest.waitMs(1500);
	// A blocker in the line of fire: the shot goes astray
	b.RangedSkill = 300;
	bro.getSkills().update();
	local blocker = foe(center.getNextTile(0).getNextTile(0).getNextTile(0));
	reset(blocker, 5000, 0);
	blocker.m.MoraleState = ::Const.MoraleState.Ignore;
	local list = [];
	for (local i = 0; i < 40; i++)
	{
		::Math.seedRandom(4000 + i);
		local r = attackLogged(skill, bro, enemy);
		list.push((r.Hit ? "H" : "M") + chanceIn(r.Lines));
	}
	facts("ranged with a blocker", list);
	fact("ranged with a blocker, shown " + skill.getHitchance(enemy));
	yield ::BBTest.waitMs(1500);
	enemy.kill();
	blocker.kill();
	strip(bro);
}, tactical);

// Melee skill of -200: vanilla skips the 5-95 limits
::BBTest.add("facts skill of -200", function() {
	local center = findRoom(2);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0));
	equip(bro, ::new("scripts/items/weapons/arming_sword"));
	local skill = bro.getSkills().getAttackOfOpportunity();
	bro.getBaseProperties().MeleeSkill = -200;
	bro.getSkills().update();
	local hits = 0;
	for (local i = 0; i < 1000; i++)
	{
		reset(enemy, 1000, 0);
		if (skill.attackEntity(bro, enemy))
			hits++;
	}
	fact("melee skill -200: hits in 1000 " + (hits == 0 ? "none" : "some"));
	::logInfo("[BBTEST] NOTE hits " + hits);
	enemy.kill();
}, tactical);

::BBTest.add("facts throw spear on a diversion", function() {
	local center = findLine(3);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0).getNextTile(0).getNextTile(0));
	enemy.getItems().equip(::new("scripts/items/shields/wooden_shield"));
	reset(enemy, 5000, 0);
	enemy.m.MoraleState = ::Const.MoraleState.Ignore;
	local b = bro.getBaseProperties();
	b.HitChance[::Const.BodyPart.Head] = -1000.0;
	foreach (extra in [0.0, 50.0])
	{
		foreach (allow in [true, false])
		{
			strip(bro);
			local spear = ::new("scripts/items/weapons/throwing_spear");
			spear.m.RegularDamage = 40;
			spear.m.RegularDamageMax = 40;
			bro.getItems().equip(spear);
			b.DamageAdditionalWithEachTile = extra;
			bro.getSkills().update();
			local skill = bro.getSkills().getSkillByID("actives.throw_spear");
			::BBTest.assert(skill != null, "no throw spear");
			enemy.m.Hitpoints = 5000;
			skill.attackEntity(bro, enemy, allow);
			if (extra != 0.0)	// what onUse does after the attack
				bro.getItems().unequip(spear);
			yield ::BBTest.waitMs(1500);
			fact("throw spear, diversion allowed " + allow + ", per tile " + extra + ": damage " + (5000 - enemy.getHitpoints()));
		}
	}
	b.DamageAdditionalWithEachTile = 0.0;
	enemy.kill();
	strip(bro);
}, tactical);

::BBTest.add("facts assault on a staggered enemy", function() {
	local center = findRoom(2);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.waitUntil(@() ::BBTest.getActiveEntity() != null && ::BBTest.getActiveEntity().isPlayerControlled(), 30000, "a player turn");
	bro = ::BBTest.getActiveEntity();
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0));
	reset(enemy, 1000, 0);
	equip(bro, ::new("scripts/items/weapons/poleaxe"));
	::BBTest.setUnlimited(bro);
	enemy.getSkills().add(::new("scripts/skills/effects/staggered_effect"));
	local state = startLog();
	local skill = bro.getSkills().getSkillByID("actives.assault");
	skill.use(enemy.getTile());
	yield ::BBTest.waitMs(1200);
	local lines = stopLog(state);
	local names = "";
	foreach (l in lines)
	{
		local i = l.find(" uses ");
		if (i != null)
			names += " " + l.slice(i + 6, l.find(" and ", i));
	}
	fact("assault: names in the log:" + names + "; name afterwards " + skill.getName());
	enemy.kill();
	strip(bro);
}, tactical);

::BBTest.add("facts return value of a thrown bomb", function() {
	local center = findLine(3);
	yield ::BBTest.waitUntil(@() ::BBTest.getActiveEntity() != null && ::BBTest.getActiveEntity().isPlayerControlled(), 30000, "a player turn");
	local bro = ::BBTest.getActiveEntity();
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0).getNextTile(0).getNextTile(0));
	reset(enemy, 1000, 0);
	::BBTest.setUnlimited(bro);
	foreach (pair in [["acid_flask_item", "actives.throw_acid_flask"], ["daze_bomb_item", "actives.throw_daze_bomb"], ["smoke_bomb_item", "actives.throw_smoke_bomb"]])
	{
		strip(bro);
		bro.getItems().equip(::new("scripts/items/tools/" + pair[0]));
		local skill = bro.getSkills().getSkillByID(pair[1]);
		::BBTest.assert(skill != null, "no " + pair[1]);
		local ret = skill.use(enemy.getTile());
		fact(pair[1] + " returns " + ret);
		yield ::BBTest.waitMs(1200);
	}
	enemy.kill();
}, tactical);

::BBTest.add("facts hidden attacker is revealed at once", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	local size = ::Tactical.getMapSize();
	local far = null;
	for (local x = 2; x < size.X - 2 && far == null; x++)
	{
		for (local y = 2; y < size.Y - 2 && far == null; y++)
		{
			local t = ::Tactical.getTileSquare(x, y);
			if (t.IsEmpty && !t.IsVisibleForPlayer)
				far = t;
		}
	}
	::BBTest.assert(far != null, "no hidden tile");
	local enemy = foe(far);
	local before = enemy.isHiddenToPlayer();
	bro.onAttacked(enemy);
	fact("hidden attacker: hidden before " + before + ", right after onAttacked " + enemy.isHiddenToPlayer());
	enemy.kill();
}, tactical);

::BBTest.add("facts benchmarks", function() {
	local center = findRoom(2);
	local bro = ::BBTest.getPlayerBros()[0];
	yield ::BBTest.placeAt(bro, center);
	yield arrived();
	local enemy = foe(center.getNextTile(0));
	equip(bro, ::new("scripts/items/weapons/arming_sword"));
	reset(enemy, 30000, 0);
	enemy.m.MoraleState = ::Const.MoraleState.Ignore;
	local ctx = { Bro = bro, Enemy = enemy, Skill = bro.getSkills().getAttackOfOpportunity() };
	foreach (round in [1, 2, 3])
	{
		::BBTest.bench("skills update", function() { this.Bro.getSkills().update(); }.bindenv(ctx), 1000);
		::BBTest.bench("getHitchance", function() { this.Skill.getHitchance(this.Enemy); }.bindenv(ctx), 1000);
		::BBTest.bench("attackEntity", function() { this.Skill.attackEntity(this.Bro, this.Enemy); this.Enemy.m.Hitpoints = 30000; }.bindenv(ctx), 200);
	}
	enemy.kill();
	strip(bro);
}, tactical);
