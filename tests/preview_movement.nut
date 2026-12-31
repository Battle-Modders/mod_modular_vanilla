// The preview movement (actor.getPreviewMovement) while the player has a path selected

// Adds a tactical test that runs with MSU's setting ExpandedSkillTooltips on or off. Costs are only previewed by MV,
// i.e. actor.isPreviewing() can only be true, when it is on. MSU's default is off.
// The test is skipped if a mod has locked the setting to the other value (Reforged requires it to be on).
local function addTest( _name, _isExpandedSkillTooltips, _fn )
{
	::BBTest.add("preview movement: " + _name, function() {
		local setting = ::getModSetting("mod_msu", "ExpandedSkillTooltips");
		local oldValue = setting.getValue();
		if (oldValue != _isExpandedSkillTooltips)
		{
			if (setting.isLocked())
			{
				::logInfo("skipped: ExpandedSkillTooltips is locked");
				return;
			}
			setting.set(_isExpandedSkillTooltips, false, false);
		}

		// Resumed here instead of yielding the generator to the runner, so that the setting is also restored when an assert fails
		local test = _fn();
		while (true)
		{
			local wait;
			try
			{
				wait = resume test;
			}
			catch (error)
			{
				if (setting.getValue() != oldValue)
					setting.set(oldValue, false, false);
				throw error;
			}
			if (test.getstatus() == "dead")
				break;
			yield wait;
		}

		if (setting.getValue() != oldValue)
			setting.set(oldValue, false, false);
	}, { Phase = ::BBTest.Phase.Tactical, FreshBattle = true });
}

// A mouse event whose position is on _tile, or null if the tile isn't on the screen
local function getMouseEvent( _tile )
{
	local mode = ::Settings.getVideoMode();
	for (local x = 10; x < mode.Width; x += 25)
	{
		for (local y = 10; y < mode.Height; y += 25)
		{
			local coords = ::Tactical.screenToTile(x, y);
			if (coords.X < 0 || coords.Y < 0 || !::Tactical.isValidTile(coords.X, coords.Y))
				continue;
			if (::Tactical.getTile(coords).ID == _tile.ID)
				return { function getX() { return x; }, function getY() { return y; } };
		}
	}
	return null;
}

// Clicks _tile like the player does while no action or a path is selected
local function click( _bro, _tile )
{
	local event = getMouseEvent(_tile);
	::BBTest.assert(event != null, "the tile isn't on the screen");
	if (::Tactical.State.m.CurrentActionState == null)
		::Tactical.State.computeEntityPath(_bro, event);
	else
		::Tactical.State.executeEntityTravel(_bro, event);
}

// An empty, discovered tile at _distance from the tile of _bro and on the screen
local function findTile( _bro, _distance, _excludedID = null )
{
	local size = ::Tactical.getMapSize();
	local myTile = _bro.getTile();
	for (local x = 1; x < size.X - 1; x++)
	{
		for (local y = 1; y < size.Y - 1; y++)
		{
			local t = ::Tactical.getTileSquare(x, y);
			if (t.IsEmpty && t.IsDiscovered && t.ID != _excludedID && t.getDistanceTo(myTile) == _distance && getMouseEvent(t) != null)
				return t;
		}
	}
	return null;
}

local function waitForBro()
{
	yield ::BBTest.waitUntil(@() ::BBTest.getActiveEntity() != null && ::BBTest.getActiveEntity().isPlayerControlled() && !::Tactical.State.isInputLocked(), 20000, "a player character to be active");
	::Tactical.getCamera().moveTo(::BBTest.getActiveEntity());
	yield ::BBTest.waitMs(1500);
}

local function cancel( _bro )
{
	if (::Tactical.State.m.CurrentActionState != null)
		::Tactical.State.cancelEntityPath(_bro);
}

addTest("start, end and destination", true, function() {
	yield waitForBro();
	local bro = ::BBTest.getActiveEntity();
	local near = findTile(bro, 1), far = findTile(bro, 6);
	::BBTest.assert(near != null && far != null, "no tiles found");

	click(bro, near);
	local movement = bro.getPreviewMovement();
	::BBTest.assert(bro.isPreviewing(), "not previewing an affordable movement");
	::BBTest.assertEq(bro.getTile().ID, movement.Start.ID);
	::BBTest.assertEq(near.ID, movement.End.ID);
	::BBTest.assertEq(near.ID, movement.Destination.ID);

	// Out of reach
	bro.setActionPoints(4);
	click(bro, far);
	movement = bro.getPreviewMovement();
	::BBTest.assert(bro.isPreviewing() && movement.Tiles > 0, "no step previewed");
	::BBTest.assertEq(bro.getTile().ID, movement.Start.ID);
	::BBTest.assertEq(far.ID, movement.Destination.ID);
	::BBTest.assertNotEq(far.ID, movement.End.ID);

	cancel(bro);
	::BBTest.assert(bro.getPreviewMovement() == null && !bro.isPreviewing(), "preview left after cancelling");
});

addTest("no affordable step", true, function() {
	yield waitForBro();
	local bro = ::BBTest.getActiveEntity();
	local near = findTile(bro, 1), far = findTile(bro, 4);
	::BBTest.assert(near != null && far != null, "no tiles found");

	click(bro, near);
	::BBTest.assert(bro.isPreviewing(), "not previewing an affordable movement");

	// From an affordable path to one without any affordable step
	bro.setActionPoints(0);
	click(bro, far);
	local movement = bro.getPreviewMovement();
	::BBTest.assert(movement != null, "no preview movement without an affordable step");
	::BBTest.assertEq(0, movement.Tiles);
	::BBTest.assertEq(far.ID, movement.Destination.ID);
	::BBTest.assertEq(bro.getTile().ID, movement.Start.ID);
	::BBTest.assert(!bro.isPreviewing(), "isPreviewing without an affordable step");
	::BBTest.assert(::Tactical.TurnSequenceBar.m.ActiveEntityCostsPreview == null, "costs of the previous path left");

	// A second click on the same tile keeps the path selected
	click(bro, far);
	::BBTest.assertEq(::Const.Tactical.ActionState.ComputePath, ::Tactical.State.m.CurrentActionState);
	::BBTest.assert(bro.getPreviewMovement() != null, "preview movement lost by the second click");

	cancel(bro);
	::BBTest.assert(bro.getPreviewMovement() == null, "preview movement left after cancelling");
});

// Vanilla still shows the costs then, but isPreviewing() is always false
addTest("no affordable step without ExpandedSkillTooltips", false, function() {
	yield waitForBro();
	local bro = ::BBTest.getActiveEntity();
	local near = findTile(bro, 1), far = findTile(bro, 4);
	::BBTest.assert(near != null && far != null, "no tiles found");

	click(bro, near);
	::BBTest.assert(::Tactical.TurnSequenceBar.m.ActiveEntityCostsPreview != null, "no costs of an affordable movement");
	::BBTest.assertEq(near.ID, bro.getPreviewMovement().Destination.ID);

	bro.setActionPoints(0);
	click(bro, far);
	::BBTest.assert(::Tactical.TurnSequenceBar.m.ActiveEntityCostsPreview == null, "costs of the previous path left");
	::BBTest.assertEq(0, bro.getPreviewMovement().Tiles);
	::BBTest.assertEq(far.ID, bro.getPreviewMovement().Destination.ID);
	cancel(bro);
});

addTest("path no longer affordable when confirming it", true, function() {
	yield waitForBro();
	local bro = ::BBTest.getActiveEntity();
	local near = findTile(bro, 1);
	::BBTest.assert(near != null, "no tile found");

	click(bro, near);
	::BBTest.assert(bro.isPreviewing(), "not previewing an affordable movement");

	bro.setActionPoints(0);
	click(bro, near);
	::BBTest.assertEq(::Const.Tactical.ActionState.ComputePath, ::Tactical.State.m.CurrentActionState);
	::BBTest.assertEq(0, bro.getPreviewMovement().Tiles);
	::BBTest.assertEq(near.ID, bro.getPreviewMovement().Destination.ID);
	::BBTest.assert(!bro.isPreviewing(), "isPreviewing without an affordable step");
	::BBTest.assert(::Tactical.TurnSequenceBar.m.ActiveEntityCostsPreview == null, "outdated costs left");
	cancel(bro);
});

addTest("kept while the path stays selected", true, function() {
	yield waitForBro();
	local bro = ::BBTest.getActiveEntity();
	local near = findTile(bro, 1);
	::BBTest.assert(near != null, "no tile found");
	local other = findTile(bro, 1, near.ID);
	::BBTest.assert(other != null, "no second tile found");
	click(bro, near);

	// Moving the camera by dragging
	local state = ::Tactical.State;
	state.m.WasInCameraMovementMode = true;
	click(bro, near);
	state.m.WasInCameraMovementMode = false;
	::BBTest.assertEq(::Const.Tactical.ActionState.ComputePath, state.m.CurrentActionState);
	::BBTest.assert(bro.isPreviewing() && bro.getPreviewMovement() != null, "preview lost by moving the camera");
	::BBTest.assert(bro.getSkills().m.IsPreviewing, "MSU's preview lost by moving the camera");

	// Vanilla rejects the click on another tile and keeps the path, e.g. when rooted or when the tile is undiscovered
	bro.getCurrentProperties().IsRooted = true;
	click(bro, other);
	bro.getCurrentProperties().IsRooted = false;
	::BBTest.assertEq(other.ID, state.m.LastTileSelected.ID);
	::BBTest.assertEq(::Const.Tactical.ActionState.ComputePath, state.m.CurrentActionState);
	::BBTest.assertEq(near.ID, bro.getPreviewMovement().Destination.ID);
	::BBTest.assert(bro.getSkills().m.IsPreviewing, "MSU's preview lost by a rejected click");

	// Another tile. Vanilla treats a second click on the rejected tile as the confirmation of the old path,
	// so we have to click the first tile again in between.
	click(bro, near);
	::BBTest.assertEq(::Const.Tactical.ActionState.ComputePath, state.m.CurrentActionState);
	::BBTest.assertEq(near.ID, bro.getPreviewMovement().Destination.ID);
	click(bro, other);
	::BBTest.assertEq(::Const.Tactical.ActionState.ComputePath, state.m.CurrentActionState);
	::BBTest.assertEq(other.ID, bro.getPreviewMovement().Destination.ID);

	// Moving
	click(bro, other);
	::BBTest.assertEq(::Const.Tactical.ActionState.TravelPath, state.m.CurrentActionState);
	::BBTest.assert(bro.getPreviewMovement() == null && !bro.isPreviewing(), "preview left when moving");
	yield ::BBTest.waitUntil(@(c) c.Bro.getTile().ID == c.Tile.ID && !::Tactical.getNavigator().IsTravelling, 10000, "the movement to end", { Bro = bro, Tile = other });
});

addTest("MV_runWithoutPreviewMovement", true, function() {
	yield waitForBro();
	local bro = ::BBTest.getActiveEntity();
	local near = findTile(bro, 1);
	::BBTest.assert(near != null, "no tile found");
	click(bro, near);

	local movement = bro.getPreviewMovement();
	local inside = bro.MV_runWithoutPreviewMovement(function( _a, _b ) {
		return { Movement = this.getPreviewMovement(), IsPreviewing = this.isPreviewing(), Sum = _a + _b };
	}, bro, 1, 2);
	::BBTest.assert(inside.Movement == null && !inside.IsPreviewing, "preview movement visible inside the function");
	::BBTest.assertEq(3, inside.Sum);
	::BBTest.assert(bro.getPreviewMovement() == movement && bro.isPreviewing(), "preview movement not restored");
	cancel(bro);
});
