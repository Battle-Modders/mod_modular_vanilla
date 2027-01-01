// Game block 3, for the architecture review. Results are FACT lines.
// "costs" and "bench actives": with the frozen MV and with the prototype in tests\proto, both --isolated.
// "crossbow": needs Reforged. "snapshot" and "preview": with MV, alone and with Reforged.

local hasReforged = ::Hooks.hasMod("mod_reforged");

local function fact( _text )
{
	::logInfo("[BBTEST] FACT " + _text);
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

local function playerTurn()
{
	return ::BBTest.waitUntil(function() {
		local a = ::BBTest.getActiveEntity();
		return a != null && a.isPlayerControlled() && !::Tactical.State.isInputLocked();
	}, 60000, "the turn of a bro");
}

// the base class can't be created with ::new, this perk only has create()
local function helperSkill( _id )
{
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

// The proposal: a copy of the m tables of all skills, at every level of their parents, like MSU's saveBaseValues
local function createSnapshot( _container )
{
	local ret = { Skills = clone _container.m.Skills, SkillsToAdd = clone _container.m.SkillsToAdd, Scheduled = clone _container.m.ScheduledChangesSkills, Tables = [] };
	foreach (s in _container.m.Skills)
	{
		local obj = s;
		while (true)
		{
			ret.Tables.push(obj.m);
			ret.Tables.push(clone obj.m);
			if (obj.ClassName == "skill" || !("SuperName" in obj))
				break;
			obj = obj[obj.SuperName];
		}
	}
	return ret;
}

local function restoreSnapshot( _container, _snapshot )
{
	_container.m.Skills = _snapshot.Skills;
	_container.m.SkillsToAdd = _snapshot.SkillsToAdd;
	_container.m.ScheduledChangesSkills = _snapshot.Scheduled;
	local t = _snapshot.Tables;
	for (local i = 0; i < t.len(); i += 2)
	{
		local target = t[i];
		foreach (k, v in t[i + 1])
			target[k] = v;
	}
}

// Runs _function(_arg) in the previewed state, with a snapshot instead of a second update
local function runInPreview( _actor, _function, _arg )
{
	local container = _actor.getSkills();
	local snapshot = createSnapshot(container);
	local properties = _actor.m.CurrentProperties;
	local was = _actor.m.MV_IsPreviewing;
	_actor.m.MV_IsPreviewing = true;
	_actor.m.MV_IsDoingPreviewUpdate = true;
	container.update();
	_actor.m.MV_IsDoingPreviewUpdate = false;
	_function(_arg);
	_actor.m.MV_IsPreviewing = was;
	_actor.m.CurrentProperties = properties;
	restoreSnapshot(container, snapshot);
}

// An effect that previews 100 less initiative. In a function of its own: closures in a test can't read its locals
local function initiativeSkill()
{
	local s = helperSkill("effects.review_initiative");
	s.onUpdate = function( _properties )
	{
		if (this.getContainer().getActor().isPreviewing())
			_properties.Initiative -= 100;
	};
	return s;
}

local function removingSkill()
{
	local s = helperSkill("effects.review_removing");
	s.onUpdate = function( _properties )
	{
		if (this.getContainer().getActor().isPreviewing())
			this.removeSelf();
	};
	return s;
}

local function costSkill( _attack )
{
	local s = helperSkill("effects.review_cost");
	s.onAfterUpdate = function( _properties )
	{
		if (this.getContainer().getActor().isPreviewing())
			_attack.m.ActionPointCost = 1;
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

// Counts the calls to the UI and passes them on to the real handle
local function countingHandle( _real, _ctx )
{
	return {
		function asyncCall( _name, ... )
		{
			_ctx.Calls.push(_name);
			if (vargv.len() == 0)
				return _real.asyncCall(_name);
			return _real.asyncCall(_name, vargv[0]);
		}
		function call( _name, _arg )
		{
			_ctx.Calls.push(_name);
			return _real.call(_name, _arg);
		}
	};
}

local function previewCosts( _ctx )
{
	_ctx.Bar.setActiveEntityCostsPreview({ ActionPoints = _ctx.Attack.getActionPointCost(), Fatigue = _ctx.Attack.getFatigueCost(), SkillID = _ctx.Attack.getID() });
}

local function props( _actor )
{
	local p = _actor.getCurrentProperties();
	return "melee defense " + p.getMeleeDefense() + ", initiative " + _actor.getInitiative();
}

local function joined( _list )
{
	local ret = "";
	foreach (e in _list)
		ret += (ret == "" ? "" : " ") + e;
	return ret;
}

local tactical = { Phase = ::BBTest.Phase.Tactical, FreshBattle = true };

// (1) The speed of a skills update with many converted actives
::BBTest.add("b3 bench actives", function() {
	local bro = ::BBTest.getPlayerBros()[0];
	strip(bro);
	foreach (name in ["slash", "bash", "chop", "cleave", "hook", "impale", "repel", "reap_skill", "stab", "puncture", "swing", "split"])
		bro.getSkills().add(::new("scripts/skills/actives/" + name));
	foreach (on in [false, true])
	{
		foreach (m in ["IsSpecializedInSwords", "IsSpecializedInMaces", "IsSpecializedInAxes", "IsSpecializedInCleavers", "IsSpecializedInPolearms", "IsSpecializedInDaggers"])
			bro.getBaseProperties()[m] = on;
		foreach (round in [1, 2, 3])
			::BBTest.bench("update with 12 actives, masteries " + on, function() { this.getSkills().update(); }.bindenv(bro), 2000);
	}
	fact("b3 number of skills " + bro.getSkills().m.Skills.len());
}, tactical);

// (2) The base item's own addSkill, and the state of the named item
::BBTest.add("b3 crossbow", function() {
	if (!hasReforged)
		return;
	local bro = ::BBTest.getPlayerBros()[0];
	foreach (file in ["scripts/items/weapons/heavy_crossbow", "scripts/items/weapons/named/named_crossbow"])
	{
		strip(bro);
		local item = ::new(file);
		item.m.FatigueOnSkillUse = 0;
		item.setLoaded(false);
		bro.getItems().equip(item);
		local reload = bro.getSkills().getSkillByID("actives.reload_bolt");
		fact("b3 " + file + ": base item " + item.m.BaseItemScript + ", reload " + (reload == null ? "missing" : reload.m.ActionPointCost + " AP, base value " + reload.getBaseValue("ActionPointCost")));
		if (item.m.BaseItemScript != null)
			fact("b3 IsLoaded: named item " + item.m.IsLoaded + ", new base item " + ::new(item.m.BaseItemScript).m.IsLoaded + ", copied field " + (item.getBaseItemFields().find("IsLoaded") != null));
	}
	strip(bro);
}, tactical);

// (3) Snapshot and restore against the second update, and the two defects G3-3 and G3-4
::BBTest.add("b3 snapshot", function() {
	yield playerTurn();
	local bro = ::BBTest.getActiveEntity();
	local skills = bro.getSkills();
	strip(bro);
	bro.getItems().equip(::new("scripts/items/weapons/arming_sword"));
	skills.add(::new("scripts/skills/perks/perk_dodge"));
	skills.add(initiativeSkill());
	skills.add(removingSkill());
	skills.update();
	// isPreviewing needs a previewed skill
	bro.m.MV_PreviewSkill = ::MSU.asWeakTableRef(skills.getAttackOfOpportunity());

	local ctx = { Actor = bro, Inside = "" };
	fact("b3 before: " + props(bro) + ", skills " + skills.m.Skills.len());
	runInPreview(bro, function( _c ) { _c.Inside = props(_c.Actor); }, ctx);
	fact("b3 inside the snapshot preview: " + ctx.Inside);
	fact("b3 after the snapshot preview: " + props(bro) + ", removing skill is garbage " + skills.getSkillByID("effects.review_removing").isGarbage());
	skills.update();
	fact("b3 after the next update: " + props(bro) + ", removing skill is there " + skills.hasSkill("effects.review_removing"));

	skills.MV_runBetweenPreviewUpdates(function() {}, bro);
	fact("b3 after today's preview: " + props(bro));
	skills.update();
	fact("b3 after the next update: removing skill is there " + skills.hasSkill("effects.review_removing"));

	skills.removeByID("effects.review_initiative");
	skills.update();
	foreach (round in [1, 2, 3])
	{
		::BBTest.bench("second preview update", function() { this.getSkills().MV_doPreviewUpdate(false); }.bindenv(bro), 500);
		::BBTest.bench("snapshot and restore", function() { restoreSnapshot(this.getSkills(), createSnapshot(this.getSkills())); }.bindenv(bro), 500);
	}
	local snapshot = createSnapshot(skills);
	local fields = 0;
	for (local i = 0; i < snapshot.Tables.len(); i += 2)
		fields += snapshot.Tables[i].len();
	fact("b3 snapshot: " + skills.m.Skills.len() + " skills, " + (snapshot.Tables.len() / 2) + " tables, " + fields + " fields");
	bro.m.MV_PreviewSkill = null;
}, tactical);

// (4) The preview without MV's JSHandle swap: the original (MSU and vanilla) runs inside the previewed state.
// With the setting off, MV's hook passes the call straight to the original.
::BBTest.add("b3 preview without swap", function() {
	yield playerTurn();
	local bar = ::Tactical.TurnSequenceBar.get();
	local bro = ::BBTest.getActiveEntity();
	strip(bro);
	bro.getItems().equip(::new("scripts/items/weapons/arming_sword"));
	bro.setActionPoints(9);
	bro.setFatigue(0);
	local attack = bro.getSkills().getAttackOfOpportunity();
	bro.getSkills().add(costSkill(attack));
	bro.getSkills().update();
	local setting = ::getModSetting("mod_msu", "ExpandedSkillTooltips");
	local old = setting.getValue();
	local ctx = { Bar = bar, Attack = attack, Costs = [], Calls = [] };
	recordAffordable(attack, ctx);
	local real = bar.m.JSHandle;

	foreach (proposal in [false, true])
	{
		ctx.Costs = [];
		ctx.Calls = [];
		// the field, because Reforged locks the setting and set() then only logs an error
		setting.Value = !proposal;
		fact("b3 preview, " + (proposal ? "proposal" : "today") + ": ExpandedSkillTooltips reads " + setting.getValue() + ", locked " + setting.isLocked());
		bar.resetActiveEntityCostsPreview();
		bar.m.JSHandle = countingHandle(real, ctx);
		if (proposal)
		{
			bro.m.MV_PreviewSkill = ::MSU.asWeakTableRef(attack);
			runInPreview(bro, previewCosts, ctx);
			bro.m.MV_PreviewSkill = null;
		}
		else
		{
			previewCosts(ctx);
		}
		bar.m.JSHandle = real;
		fact("b3 preview, " + (proposal ? "proposal" : "today") + ": calls to the UI [" + joined(ctx.Calls) + "], cost seen by the UI's query [" + joined(ctx.Costs) + "], preview AP " + bro.getPreviewActionPoints() + ", cost afterwards " + attack.getActionPointCost());
	}
	setting.Value = old;
	bar.resetActiveEntityCostsPreview();
}, tactical);
