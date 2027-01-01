// Batch 2 (slices A3 and A5). Runs with Modular Vanilla (MV) and with the empty mod in tests\vanilla_baseline, both --isolated.
// Every result is a FACT line, compare the two runs with tools\compare_facts.py. Tests marked "MV only" do nothing without MV.

local hasMV = "ModularVanilla" in ::getroottable();

local function fact( _text )
{
	::logInfo("[BBTEST] FACT " + _text);
}

local function expanded( _value )
{
	::getModSetting("mod_msu", "ExpandedSkillTooltips").set(_value);
}

local function previewing( _actor )
{
	return hasMV ? "" + _actor.isPreviewing() : "no MV";
}

local function strip( _actor )
{
	foreach (slot in [::Const.ItemSlot.Mainhand, ::Const.ItemSlot.Offhand])
	{
		local old = _actor.getItems().getItemAtSlot(slot);
		if (old != null && old != -1)
			_actor.getItems().unequip(old);
	}
}

// Gives the active bro an arming sword and full Action Points, returns its attack
local function arm( _bro )
{
	strip(_bro);
	_bro.getItems().equip(::new("scripts/items/weapons/arming_sword"));
	_bro.setActionPoints(9);
	_bro.setFatigue(0);
	_bro.getSkills().update();
	return _bro.getSkills().getAttackOfOpportunity();
}

local function playerTurn()
{
	return ::BBTest.waitUntil(function() {
		local a = ::BBTest.getActiveEntity();
		return a != null && a.isPlayerControlled() && !::Tactical.State.isInputLocked();
	}, 60000, "the turn of a bro");
}

// An effect of our own, its functions are replaced by the tests
local function helperSkill( _id )
{
	// the base class can't be created with ::new, this perk only has create()
	local s = ::new("scripts/skills/perks/perk_captain");
	s.m.ID = _id;
	s.m.Name = _id;
	s.m.Type = ::Const.SkillType.StatusEffect;
	s.m.Order = ::Const.SkillOrder.Any;
	s.m.IsActive = false;
	s.m.IsHidden = true;
	s.m.IsSerialized = false;
	return s;
}

local function previewCostSkill( _attack, _cost )
{
	local s = helperSkill("effects.review_cost");
	s.onAfterUpdate = function( _properties )
	{
		if (this.getContainer().getActor().isPreviewing())
			_attack.m.ActionPointCost = _cost;
	};
	return s;
}

local function recordAffordable( _attack, _ctx )
{
	_attack.isAffordablePreview = function()
	{
		_ctx.Costs.push(this.getActionPointCost());
		return true;
	};
}

local function propertySkill( _id, _fn )
{
	local s = helperSkill(_id);
	s.onUpdate = function( _properties )
	{
		if (this.getContainer().getActor().isPreviewing())
			_fn(_properties);
	};
	return s;
}

local function countTurnStarts( _ctx )
{
	local s = helperSkill("effects.review_turns");
	s.onTurnStart = function() { _ctx.Starts++; };
	return s;
}

local function previewBelowZero()
{
	local s = helperSkill("effects.review_below");
	s.onCostsPreview = function( _costsPreview ) { _costsPreview.actionPointsPreview = -1; };
	return s;
}

local tactical = { Phase = ::BBTest.Phase.Tactical, FreshBattle = true };

::BBTest.add("A3-1 turn start after a round alone in the bar", function() {
	local bar = ::Tactical.TurnSequenceBar;
	local bro = ::BBTest.getPlayerBros()[0];
	bro.getBaseProperties().Initiative = 1000;
	bro.getSkills().update();
	yield ::BBTest.nextRound();
	yield playerTurn();
	::BBTest.assertEq(bro.getID(), ::BBTest.getActiveEntity().getID());
	local ctx = { Starts = 0 };
	bro.getSkills().add(countTurnStarts(ctx));
	// like the small Ifrits: a new enemy is only part of the next round
	::BBTest.spawnEntity("scripts/entity/tactical/enemies/bandit_thug", ::BBTest.findEmptyTileNear(bro.getTile(), 6));
	foreach (a in clone bar.m.CurrentEntities)
	{
		if (a.getID() != bro.getID())
			bar.removeEntity(a);	// what a death does
	}
	bro.setFatigue(40);
	fact("A3-1: entities left in the round " + bar.m.CurrentEntities.len() + ", in the battle " + bar.m.AllEntities.len() + ", TurnPosition " + bar.m.TurnPosition);
	local round = bar.getCurrentRound();
	bar.initNextTurn();
	yield ::BBTest.waitUntil(@(c) ::Tactical.TurnSequenceBar.getCurrentRound() > c.round && ::BBTest.getActiveEntity() != null, 20000, "the next round", { round = round });
	yield ::BBTest.waitMs(1500);
	fact("A3-1: next round: active is the bro " + (::BBTest.getActiveEntity().getID() == bro.getID()) + ", turn starts " + ctx.Starts + ", fatigue " + bro.getFatigue() + " (was 40), IsTurnStarted " + bro.m.IsTurnStarted);
}, tactical);

::BBTest.add("A3-2 invalid click drops the preview", function() {
	yield playerTurn();
	foreach (on in [true, false])
	{
		expanded(on);
		local bro = ::BBTest.getActiveEntity();
		local attack = arm(bro);
		::Tactical.State.setActionStateBySkillId(attack.getID());
		fact("A3-2: setting " + on + ": selected: AP " + bro.getActionPoints() + ", preview AP " + bro.getPreviewActionPoints() + ", preview fatigue " + bro.getPreviewFatigue());
		::logInfo("[BBTEST] NOTE A3-2: isPreviewing " + previewing(bro));
		::Tactical.State.executeEntitySkill(bro, ::BBTest.findEmptyTileNear(bro.getTile(), 3));
		fact("A3-2: setting " + on + ": after an invalid click: still selected " + (::Tactical.State.getSelectedSkillID() == attack.getID()) + ", preview AP " + bro.getPreviewActionPoints() + ", preview fatigue " + bro.getPreviewFatigue());
		::logInfo("[BBTEST] NOTE A3-2: isPreviewing " + previewing(bro));
		::Tactical.State.cancelCurrentAction();
	}
	expanded(true);
}, tactical);

::BBTest.add("A3-3 costs that the skill bar sees in a preview (MV only)", function() {
	if (!hasMV)
		return;
	yield playerTurn();
	expanded(true);
	local bro = ::BBTest.getActiveEntity();
	local attack = arm(bro);
	bro.getSkills().add(previewCostSkill(attack, 1));
	local ctx = { Costs = [] };
	recordAffordable(attack, ctx);
	yield ::BBTest.waitMs(1000);
	ctx.Costs.clear();
	::Tactical.State.setActionStateBySkillId(attack.getID());
	local sync = ctx.Costs.len();
	yield ::BBTest.waitMs(1500);
	local line = "";
	foreach (c in ctx.Costs)
		line += " " + c;
	fact("A3-3: cost in the preview 1, normal " + attack.getActionPointCost() + "; queries before the function returned " + sync + ", costs seen by the skill bar:" + line);
	fact("A3-3: tooltip: " + attack.getCostString());
	::Tactical.State.cancelCurrentAction();
	bro.getSkills().removeByID("effects.review_cost");
}, tactical);

::BBTest.add("A3-4 removing the selected skill", function() {
	yield playerTurn();
	foreach (on in [true, false])
	{
		expanded(on);
		local bro = ::BBTest.getActiveEntity();
		local attack = arm(bro);
		::Tactical.State.setActionStateBySkillId(attack.getID());
		strip(bro);
		fact("A3-4: setting " + on + ": action state after the weapon is gone: " + ::Tactical.State.getCurrentActionState() + ", selected " + ::Tactical.State.getSelectedSkillID());
		::Tactical.State.cancelCurrentAction();
	}
	expanded(true);
}, tactical);

::BBTest.add("A3-5 preview below 0 (MV only)", function() {
	if (!hasMV)
		return;
	yield playerTurn();
	expanded(true);
	local bro = ::BBTest.getActiveEntity();
	local attack = arm(bro);
	bro.getSkills().add(previewBelowZero());
	::Tactical.State.setActionStateBySkillId(attack.getID());
	fact("A3-5: AP " + bro.getActionPoints() + ", a skill previews -1, shown " + bro.getPreviewActionPoints());
	::Tactical.State.cancelCurrentAction();
	bro.getSkills().removeByID("effects.review_below");
}, tactical);

::BBTest.add("G3-3 G3-4 what a preview leaves behind (MV only)", function() {
	if (!hasMV)
		return;
	yield playerTurn();
	expanded(true);
	local bro = ::BBTest.getActiveEntity();
	local attack = arm(bro);
	bro.getBaseProperties().Initiative = 200;
	bro.getSkills().add(::new("scripts/skills/effects/dodge_effect"));
	bro.getSkills().add(propertySkill("effects.review_ini", function( _p ) { _p.Initiative -= 100; }));
	bro.getSkills().update();
	bro.getSkills().update();
	local before = bro.getCurrentProperties().MeleeDefense;
	::Tactical.State.setActionStateBySkillId(attack.getID());
	local during = bro.getCurrentProperties().MeleeDefense;
	::Tactical.State.cancelCurrentAction();
	local after = bro.getCurrentProperties().MeleeDefense;
	bro.getSkills().update();
	fact("G3-4: real melee defense with Dodge: before " + before + ", while the skill is selected " + during + ", after the cancel " + after + ", one update later " + bro.getCurrentProperties().MeleeDefense);
	bro.getSkills().removeByID("effects.review_ini");

	bro.getSkills().add(::new("scripts/skills/effects/dazed_effect"));
	bro.getSkills().add(propertySkill("effects.review_immune", function( _p ) { _p.IsImmuneToDaze = true; }));
	local dazed = bro.getSkills().hasSkill("effects.dazed");
	::Tactical.State.setActionStateBySkillId(attack.getID());
	::Tactical.State.cancelCurrentAction();
	fact("G3-3: dazed before the preview " + dazed + ", after select and cancel " + bro.getSkills().hasSkill("effects.dazed"));
	bro.getSkills().removeByID("effects.review_immune");
	bro.getSkills().removeByID("effects.dazed");
}, tactical);

::BBTest.add("G3-7 nested preview (MV only)", function() {
	if (!hasMV)
		return;
	yield playerTurn();
	expanded(true);
	local bro = ::BBTest.getActiveEntity();
	local attack = arm(bro);
	bro.getSkills().add(previewCostSkill(attack, 1));
	::Tactical.State.setActionStateBySkillId(attack.getID());
	local costs = bro.getSkills().MV_runBetweenPreviewUpdates(function( _attack ) {
		local ret = [_attack.getActionPointCost()];
		_attack.getCostString();
		ret.push(_attack.getActionPointCost());
		return ret;
	}, this, attack);
	fact("G3-7: cost inside MV_runBetweenPreviewUpdates " + costs[0] + ", after a getCostString in it " + costs[1]);
	::Tactical.State.cancelCurrentAction();
	bro.getSkills().removeByID("effects.review_cost");
}, tactical);

::BBTest.add("G3-6 other calls through the swapped JSHandle (MV only)", function() {
	if (!hasMV)
		return;
	// The call crashes the game natively (acall in turn_sequence_bar.nut:21, run b2-mv-2), try/catch does not help,
	// so it is not made here: it would end the run before the remaining tests
	fact("G3-6: asyncCall of something else: not run, it crashed the game in run b2-mv-2");
}, tactical);

::BBTest.add("A5-1 armor in the battle preparation", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	local screen = ::Tactical.State.m.CharacterScreen;
	local old = screen.m.InventoryMode;
	local helmet = ::new("scripts/items/helmets/hood");
	local sword = ::new("scripts/items/weapons/arming_sword");
	foreach (name in ["BattlePreparation", "Ground"])
	{
		screen.m.InventoryMode = ::Const.CharacterScreen.InventoryMode[name];
		foreach (item in [helmet, sword])
		{
			local ret = screen.helper_isActionAllowed(bro, [item, null], false);
			fact("A5-1: " + name + ": " + item.getName() + " " + (ret == null ? "allowed" : "refused: " + ret.error));
		}
	}
	screen.m.InventoryMode = old;
}, tactical);

::BBTest.add("A5-3 names of named items on an enemy", function() {
	local enemy = ::BBTest.getEnemies()[0];
	local all = [], nameless = "";
	all.extend(::IO.enumerateFiles("scripts/items/weapons/named"));
	all.extend(::IO.enumerateFiles("scripts/items/shields/named"));
	local n = 0;
	foreach (script in all)
	{
		local file = split(script, "/").top();
		if (file == "named_weapon" || file == "named_shield")
			continue;
		strip(enemy);
		local item = ::new(script);
		enemy.getItems().equip(item);
		n++;
		if (item.getName() == "")
			nameless += " " + file;
	}
	strip(enemy);
	fact("A5-3: " + n + " items, without a name:" + nameless);
}, tactical);

::BBTest.add("A5-5 allied wolfrider", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	foreach (name in ["PlayerAnimals", "Enemy"])
	{
		local rider = ::BBTest.spawnEntity("scripts/entity/tactical/enemies/goblin_wolfrider", ::BBTest.findEmptyTileNear(bro.getTile(), 2), ::Const.Faction[name]);
		rider.setHitpoints(rider.getHitpointsMax() * 0.3);
		rider.onUpdateInjuryLayer();
		rider.setDirty(true);
		local line = "";
		foreach (s in ["wolf", "wolf_head", "wolf_armor", "injury_body", "body", "head", "armor", "helmet"])
		{
			if (rider.hasSprite(s))
				line += " " + s + "=" + rider.getSprite(s).isFlippedHorizontally();
		}
		fact("A5-5: " + name + ", wound visible " + rider.getSprite("injury_body").Visible + ", flipped:" + line);
	}
	yield ::BBTest.waitMs(1500);
	yield ::BBTest.screenshot("wolfriders");
}, tactical);

local world = { Phase = ::BBTest.Phase.World };

local function countEntered( _origin, _ctx )
{
	_origin.MV_onLocationEntered = function( _location ) { _ctx.Calls++; };
}

::BBTest.add("A5-2 entering a location for the first time (MV only)", function() {
	if (!hasMV)
		return;
	local ctx = { Calls = 0 };
	local origin = ::World.Assets.getOrigin();
	countEntered(origin, ctx);
	local camp = ::BBTest.getEnemyCamps()[0];
	camp.setDiscovered(true);
	camp.m.IsVisited = false;
	camp.m.OnEnter = "event.review_does_not_exist";
	camp.onEnter();
	local first = ctx.Calls;
	camp.onEnter();
	local second = ctx.Calls - first;
	camp.m.OnEnterCallback = @(_l) null;
	camp.onEnter();
	fact("A5-2: calls: first visit with an event " + first + ", second visit " + second + ", with a contract callback " + (ctx.Calls - first - second));
	camp.m.OnEnter = null;
	camp.m.OnEnterCallback = null;
}, world);

::BBTest.add("A5-4 a trait that is listed twice", function() {
	local list = ::Const.CharacterTraits;
	local old = clone list;
	local entry = null;
	foreach (e in old)
	{
		if (e[0] == "trait.tough")
			entry = e;
	}
	for (local i = 0; i < 200; i++)
		list.push(entry);
	local roster = ::World.createRoster(987654);
	local errors = 0, error = null, n = 0;
	for (local i = 0; i < 40 && errors == 0; i++)
	{
		local bro = roster.create("scripts/entity/tactical/player");
		try { bro.setStartValuesEx(["farmhand_background"]); }
		catch (e) { errors++; error = "" + e; }
		n++;
	}
	::World.deleteRoster(987654);
	list.clear();
	list.extend(old);
	fact("A5-4: errors " + errors + ", " + error);
	::logInfo("[BBTEST] NOTE A5-4: after " + n + " bros");
}, world);

local function patchFinish( _state, _origin, _ctx )
{
	local original = _state.onCombatFinished;
	_state.onCombatFinished = function()
	{
		_ctx.Finished++;
		::Time.scheduleEvent(::TimeUnit.Real, 1, function( _c ) { _c.Events++; }, _ctx);
		return original.call(this);
	};
	if (hasMV)
		_origin.MV_onWorldEntitySpawned = function( _entity ) { _ctx.Spawned++; };
}

::BBTest.add("A5-6 events scheduled when a battle is over", function() {
	local ctx = { Finished = 0, Events = 0, Spawned = 0 };
	patchFinish(::World.State.get(),::World.Assets.getOrigin(), ctx);
	yield ::BBTest.attackLocation(::BBTest.getEnemyCamps()[0]);
	yield ::BBTest.endCombat();
	yield ::BBTest.waitMs(4000);
	fact("A5-6: onCombatFinished " + ctx.Finished + ", events that ran " + ctx.Events);
	::logInfo("[BBTEST] NOTE A5-6: MV_onWorldEntitySpawned calls " + ctx.Spawned);
}, world);

// --- from agy's review of A5, all MV only ---

local function recordOrder( _settlement, _origin, _order )
{
	_origin.MV_onLocationEntered = function( _l ) { _order.push("event"); };
	foreach (name in ["updateSituations", "updateRoster", "updateShop"])
	{
		local n = name, original = _settlement[name];
		_settlement[name] = function( ... )
		{
			_order.push(n);
			vargv.insert(0, this);
			return original.acall(vargv);
		};
	}
}

::BBTest.add("G5-2 entering a settlement (MV only)", function() {
	if (!hasMV)
		return;
	local settlement = ::BBTest.getNearestSettlement();
	local order = [];
	recordOrder(settlement, ::World.Assets.getOrigin(), order);
	settlement.onEnter();
	local line = "";
	foreach (o in order)
		line += " " + o;
	fact("G5-2: order when a settlement is entered:" + line);
}, world);

local function recordSpawned( _origin, _ctx )
{
	_origin.MV_onWorldEntitySpawned = function( _entity )
	{
		_ctx.Calls++;
		_ctx.Alive = "" + _entity.isAlive();
		// getTile() on the dead entity crashes the game natively (run b2-mv-1), try/catch does not help
		_ctx.Tile = _entity.isAlive() ? "" + _entity.getTile().X : "not queried, getTile() crashed the game in run b2-mv-1";
	};
}

::BBTest.add("G5-3 an entity that dies right after it is spawned (MV only)", function() {
	if (!hasMV)
		return;
	local ctx = { Calls = 0, Alive = "", Tile = "" };
	recordSpawned(::World.Assets.getOrigin(), ctx);
	local tile = ::World.State.getPlayer().getTile();
	local free = null;
	for (local i = 0; i < 6; i++)
	{
		if (tile.hasNextTile(i) && !tile.getNextTile(i).IsOccupied)
			free = tile.getNextTile(i);
	}
	local entity = ::World.spawnLocation("scripts/entity/world/locations/battlefield_location", free.Coords);
	entity.die();
	yield ::BBTest.waitMs(1000);
	fact("G5-3: event calls " + ctx.Calls + ", alive " + ctx.Alive + ", tile " + ctx.Tile);
}, world);

::BBTest.add("G5-4 the list of backgrounds and the campaign seed (MV only)", function() {
	if (!hasMV)
		return;
	local rolls = [];
	foreach (generated in [false, true])
	{
		::Const.__MV_hasGeneratedHireableCharacterBackgrounds = generated;
		::Math.seedRandomString("REVIEW");
		::Const.MV_getHireableCharacterBackgrounds();
		rolls.push(::Math.rand(1, 1000000));
	}
	::Math.seedRandomString("REVIEW");
	rolls.push(::Math.rand(1, 1000000));
	::Math.seedRandom(::Time.getRealTime());
	fact("G5-4: first roll with the same seed: list built " + rolls[0] + ", list cached " + rolls[1] + ", without the getter " + rolls[2]);
}, world);

local function skillsOf( _item )
{
	local line = "";
	foreach (s in _item.m.SkillPtrs)
		line += " " + s.getID();
	return line;
}

::BBTest.add("G5-5 base item with a parent class of its own (MV only)", function() {
	if (!hasMV)
		return;
	local bros = ::BBTest.getPlayerBros();
	local a = bros[0], b = bros[1];
	strip(a);
	strip(b);
	local plain = ::new("scripts/items/weapons/legendary/miasma_flail_enemy");
	b.getItems().equip(plain);
	fact("G5-5: skills of the plain item:" + skillsOf(plain));
	strip(b);
	local named = ::new("scripts/items/weapons/named/named_sword");
	named.m.BaseItemScript = "scripts/items/weapons/legendary/miasma_flail_enemy";
	local error = null;
	try { named.onEquip(); }
	catch (e) { error = "" + e; }
	fact("G5-5: onEquip without a container: error " + error);
	named = ::new("scripts/items/weapons/named/named_sword");
	named.m.BaseItemScript = "scripts/items/weapons/legendary/miasma_flail_enemy";
	a.getItems().equip(named);
	fact("G5-5: skills of a named sword with it as its base:" + skillsOf(named));
	local plain2 = ::new("scripts/items/weapons/legendary/miasma_flail_enemy");
	b.getItems().equip(plain2);
	fact("G5-5: skills of a new plain item afterwards:" + skillsOf(plain2) + ", and of the named sword:" + skillsOf(named));
	strip(a);
	strip(b);
}, tactical);

::BBTest.add("G5-5 base item for an item without a parent class (MV only)", function() {
	if (!hasMV)
		return;
	local bro = ::BBTest.getPlayerBros()[0];
	local item = ::new("scripts/items/accessory/accessory");
	item.m.BaseItemScript = "scripts/items/accessory/bandage_item";
	item.setContainer(bro.getItems());
	local error = null;
	try { item.onEquip(); }
	catch (e) { error = "" + e; }
	fact("G5-5: parent class " + item.SuperName + ", error " + error);
}, tactical);

::BBTest.add("G5-11 own categories of a named weapon (MV only)", function() {
	if (!hasMV)
		return;
	local sword = ::new("scripts/items/weapons/named/named_sword");
	sword.m.Categories = "Review Blade, One-Handed";
	sword.setValuesBeforeRandomize(null);	// what create() calls without a BaseItemScript
	fact("G5-11: categories afterwards: " + sword.m.Categories);
});
