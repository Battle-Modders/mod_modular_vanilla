// Tests that need Modular Vanilla. PASS = the problem occurs as described in findings.md.

local function note( _text )
{
	::logInfo("[BBTEST] NOTE " + _text);
}

local function strip( _actor )
{
	foreach (slot in [::Const.ItemSlot.Mainhand, ::Const.ItemSlot.Offhand, ::Const.ItemSlot.Head, ::Const.ItemSlot.Body, ::Const.ItemSlot.Ammo])
	{
		local old = _actor.getItems().getItemAtSlot(slot);
		if (old != null && old != -1)
			_actor.getItems().unequip(old);
	}
}

local function foeNear( _bro, _distance )
{
	local size = ::Tactical.getMapSize();
	for (local x = 2; x < size.X - 2; x++)
	{
		for (local y = 2; y < size.Y - 2; y++)
		{
			local t = ::Tactical.getTileSquare(x, y);
			if (t.IsEmpty && t.getDistanceTo(_bro.getTile()) == _distance && ::Math.abs(t.Level - _bro.getTile().Level) <= 1)
			{
				local e = ::BBTest.spawnEntity("scripts/entity/tactical/enemies/bandit_thug", t);
				strip(e);
				e.getBaseProperties().Hitpoints = 1000;
				e.getSkills().update();
				e.m.Hitpoints = 1000;
				e.m.MoraleState = ::Const.MoraleState.Ignore;
				return e;
			}
		}
	}
	::BBTest.fail("no tile at distance " + _distance);
}

// Helpers, because functions inside a test generator can't read its locals
local function countShieldHits( _shield, _ctx )
{
	_shield.onShieldHit = function( _attacker, _skill )
	{
		_ctx.Calls++;
		if (::Tactical.State.MV_getCurrentAttackInfo() != null)
			_ctx.WithInfo++;
	};
}

local function countWrongInfo( _entity, _ctx )
{
	_entity.onDamageReceived = function( _attacker, _skill, _hitInfo )
	{
		_ctx.Hits++;
		local info = ::Tactical.State.MV_getCurrentAttackInfo();
		if (info == null || info.Target.getID() != this.getID())
			_ctx.Wrong++;
		return 0;
	};
}

local tactical = { Phase = ::BBTest.Phase.Tactical, FreshBattle = true };

::BBTest.add("A1-2 fallback for missing properties throws", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	strip(bro);
	bro.getItems().equip(::new("scripts/items/weapons/arming_sword"));
	local enemy = foeNear(bro, 1);
	local info = clone ::Const.Tactical.MV_AttackInfo;
	info.User = bro;
	info.Target = enemy;
	info.Roll = 1;
	info.ChanceToHit = 50;
	local skill = bro.getSkills().getAttackOfOpportunity();
	local error = null;
	try { skill.MV_onAttackEntityHit(info); }
	catch (e) { error = "" + e; }
	note("A1-2: error=" + error + ", container busy afterwards=" + bro.getSkills().isBusy());
	bro.getSkills().setBusy(false);
	::BBTest.assert(error != null, "no error");
	enemy.kill();
}, tactical);

::BBTest.add("A1-3 diversion chance and diversion target disagree", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	strip(bro);
	bro.getItems().equip(::new("scripts/items/weapons/short_bow"));
	bro.getItems().equip(::new("scripts/items/ammo/quiver_of_arrows"));
	local skill = bro.getSkills().getSkillByID("actives.quick_shot");
	// the first target within range that has something in the line of fire
	local target = null;
	foreach (e in ::BBTest.getEnemies())
	{
		if (skill.MV_getDiversionChance(e) > 0.0)
			target = e;
	}
	if (target == null)
	{
		local enemy = foeNear(bro, 4);
		for (local d = 3; d >= 1 && target == null; d--)
		{
			local size = ::Tactical.getMapSize();
			for (local x = 2; x < size.X - 2 && target == null; x++)
			{
				for (local y = 2; y < size.Y - 2 && target == null; y++)
				{
					local t = ::Tactical.getTileSquare(x, y);
					if (t.IsEmpty && t.getDistanceTo(enemy.getTile()) == 1 && t.getDistanceTo(bro.getTile()) == 3)
					{
						::BBTest.spawnEntity("scripts/entity/tactical/enemies/bandit_thug", t);
						if (skill.MV_getDiversionChance(enemy) > 0.0)
							target = enemy;
					}
				}
			}
		}
	}
	::BBTest.assert(target != null, "no blocked line of fire");
	local before = skill.getHitchance(target);
	skill.MV_getDiversionChance = @( _targetEntity, _propertiesForUse = null, _propertiesForDefense = null ) 0.0;
	local after = skill.getHitchance(target);
	local astray = 0;
	for (local i = 0; i < 200; i++)
	{
		if (skill.MV_getDiversionTarget(bro, target) != null)
			astray++;
	}
	note("A1-3: shown before=" + before + ", with a chance of 0=" + after + ", still astray " + astray + " of 200");
	::BBTest.assert(after > before && astray > 100, "display and attack agree");
}, tactical);

::BBTest.add("A1-7 attack info when a shield is hit", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	local results = {};
	foreach (mode in ["melee", "ranged"])
	{
		strip(bro);
		local enemy = foeNear(bro, mode == "melee" ? 1 : 4);
		local shield = ::new("scripts/items/shields/wooden_shield");
		enemy.getItems().equip(shield);
		if (mode == "melee")
			bro.getItems().equip(::new("scripts/items/weapons/arming_sword"));
		else
		{
			bro.getItems().equip(::new("scripts/items/weapons/short_bow"));
			bro.getItems().equip(::new("scripts/items/ammo/quiver_of_arrows"));
		}
		local skill = mode == "melee" ? bro.getSkills().getAttackOfOpportunity() : bro.getSkills().getSkillByID("actives.quick_shot");
		local ctx = { Calls = 0, WithInfo = 0 };
		countShieldHits(shield, ctx);
		for (local i = 0; i < 40 && ctx.Calls < 5; i++)
		{
			shield.setCondition(shield.getConditionMax());
			skill.attackEntity(bro, enemy, false);
			if (mode == "ranged")
				yield ::BBTest.waitMs(700);
		}
		results[mode] <- ctx;
		note("A1-7: " + mode + ": shield hits=" + ctx.Calls + ", with attack info=" + ctx.WithInfo);
		enemy.kill();
	}
	::BBTest.assert(results.melee.WithInfo > 0 && results.ranged.Calls > 0 && results.ranged.WithInfo == 0, "not as described");
}, tactical);

::BBTest.add("G1-1 attack info of the wrong attack while two arrows fly", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	strip(bro);
	bro.getItems().equip(::new("scripts/items/weapons/short_bow"));
	bro.getItems().equip(::new("scripts/items/ammo/quiver_of_arrows"));
	bro.getBaseProperties().RangedSkill = 300;
	bro.getSkills().update();
	local skill = bro.getSkills().getSkillByID("actives.quick_shot");
	local first = foeNear(bro, 3), second = foeNear(bro, 6);
	local ctx = { Hits = 0, Wrong = 0 };
	// onDamageReceived runs while the arrow's own hit is handled
	foreach (e in [first, second])
	{
		countWrongInfo(e, ctx);
	}
	for (local i = 0; i < 10; i++)
	{
		skill.attackEntity(bro, first, false);
		skill.attackEntity(bro, second, false);
		yield ::BBTest.waitMs(1200);
	}
	note("G1-1: hits=" + ctx.Hits + ", with the info of another attack=" + ctx.Wrong);
	first.kill();
	second.kill();
	::BBTest.assert(ctx.Wrong > 0, "always the right info");
}, tactical);

::BBTest.add("A2-1 injury of the tail lands in the wrong container", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	local tile = null;
	local size = ::Tactical.getMapSize();
	for (local x = 4; x < size.X - 4 && tile == null; x++)
	{
		for (local y = 4; y < size.Y - 4 && tile == null; y++)
		{
			local t = ::Tactical.getTileSquare(x, y);
			local ok = t.IsEmpty;
			for (local i = 0; ok && i < 6; i++)
				ok = t.hasNextTile(i) && t.getNextTile(i).IsEmpty && t.getNextTile(i).Level == t.Level;
			if (ok)
				tile = t;
		}
	}
	local head = ::Tactical.spawnEntity("scripts/entity/tactical/enemies/lindwurm", tile.Coords.X, tile.Coords.Y);
	head.setFaction(::Const.Faction.Enemy);
	local tail = head.getTail();
	local h = clone ::Const.Tactical.HitInfo;
	h.Injuries = ::Const.Injury.CuttingBody;
	h.InjuryThresholdMult = 0.0001;
	h.DamageInflictedHitpoints = 50;
	h.BodyPart = ::Const.BodyPart.Body;
	local injury = tail.MV_applyInjury(null, h);
	::BBTest.assert(injury != null, "no injury");
	local inTail = false, inBody = head.getSkills().hasSkill(injury.getID());
	foreach (s in tail.m.Skills.m.Skills)
	{
		if (s.getID() == injury.getID())
			inTail = true;
	}
	note("A2-1: " + injury.getID() + ": in the tail's container=" + inTail + ", in the body's=" + inBody);
	tail.kill();
	yield ::BBTest.waitMs(500);
	local error = null;
	try { tail.kill(); }
	catch (e) { error = "" + e; }
	note("G2-7: killing the dead tail again: error=" + error);
	::BBTest.assert(inTail && !inBody, "not as described");
}, tactical);

::BBTest.add("G2-1 a lifted ban still blocks the morale check of a bro", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	bro.getSkills().add(::new("scripts/skills/traits/insecure_trait"));
	bro.getBaseProperties().Bravery = 100;
	local rises = 0;
	for (local i = 0; i < 30; i++)
	{
		bro.setMoraleState(::Const.MoraleState.Steady);
		bro.getCurrentProperties().MV_ForbiddenMoraleStates.clear();	// what Reforged's Banshee potion does in onAfterUpdate
		bro.checkMorale(1, 1000);
		if (bro.getMoraleState() == ::Const.MoraleState.Confident)
			rises++;
	}
	bro.getCurrentProperties().MV_ForbiddenMoraleStates.clear();
	bro.setMoraleState(::Const.MoraleState.Confident);
	local direct = bro.getMoraleState() == ::Const.MoraleState.Confident;
	note("G2-1: Confident through checkMorale " + rises + " of 30, through setMoraleState " + direct);
	bro.getSkills().removeByID("trait.insecure");
	::BBTest.assert(rises == 0 && direct, "not as described");
}, tactical);

::BBTest.add("G2-4 checkMorale returns true without a change", function() {
	local enemy = foeNear(::BBTest.getPlayerBros()[0], 3);
	enemy.m.MoraleState = ::Const.MoraleState.Breaking;
	enemy.getBaseProperties().MV_ForbiddenMoraleStates.push(::Const.MoraleState.Fleeing);
	enemy.getBaseProperties().Bravery = -500;
	enemy.getSkills().update();
	local ret = enemy.checkMorale(-1, -1000);
	note("G2-4: returned " + ret + ", morale state " + enemy.getMoraleState());
	local state = enemy.getMoraleState();
	enemy.kill();
	::BBTest.assert(ret == true && state == ::Const.MoraleState.Breaking, "not as described");
}, tactical);

::BBTest.add("A2-7 forbidden states add up", function() {
	local bro = ::World.getPlayerRoster().getAll()[0];
	local list = bro.getBaseProperties().MV_ForbiddenMoraleStates;
	local before = list.len();
	local origin = ::new("scripts/scenarios/world/anatomists_scenario");
	origin.onInit();
	origin.onInit();
	local after = bro.getBaseProperties().MV_ForbiddenMoraleStates.len();
	foreach (b in ::World.getPlayerRoster().getAll())
		b.getBaseProperties().MV_ForbiddenMoraleStates.clear();
	note("A2-7: entries before=" + before + ", after two onInit=" + after);
	::BBTest.assertEq(before + 2, after);
}, { Phase = ::BBTest.Phase.World });

::BBTest.add("TimeUnit can be swapped by a wrapper", function() {
	local real = ::TimeUnit.Real;
	local error = null;
	try { ::TimeUnit.Real = ::TimeUnit.Virtual; }
	catch (e) { error = "" + e; }
	local worked = error == null && ::TimeUnit.Real == ::TimeUnit.Virtual;
	if (error == null)
		::TimeUnit.Real = real;
	note("TimeUnit: error=" + error + ", swapped=" + worked + ", restored=" + (::TimeUnit.Real == real));
});
