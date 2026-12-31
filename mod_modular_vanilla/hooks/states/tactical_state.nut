::ModularVanilla.MH.hook("scripts/states/tactical_state", function(q) {
	// Each element in this array is a weakref to an instance of MV_AttackInfo during skill.attackEntity.
	// The purpose is to allow access to the attackInfo from all functions which
	// do not get it passed directly e.g. onTargetMissed.
	q.m.__MV_CurrentAttackInfos <- [];
	// Each element in this array is a weakref to an instance of HitInfo during actor.onDamageReceived.
	// The purpose is to allow access to the HitInfo from all functions which
	// do not get it passed directly.
	// Note: We populate it during actor.onDamageReceived only. However, during regular skill attack
	// HitInfo is also first passed to onBeforeTargetHit (in skill.onScheduledTargetHit).
	q.m.__MV_CurrentHitInfos <- [];

	q.MV_getCurrentHitInfo <- { function MV_getCurrentHitInfo()
	{
		for (local i = this.m.__MV_CurrentHitInfos.len() - 1; i >= 0; i--)
		{
			local info = this.m.__MV_CurrentHitInfos[i];
			if (info != null)
			{
				return info;
			}
		}
	}}.MV_getCurrentHitInfo;

	q.MV_getCurrentAttackInfo <- { function MV_getCurrentAttackInfo()
	{
		for (local i = this.m.__MV_CurrentAttackInfos.len() - 1; i >= 0; i--)
		{
			local info = this.m.__MV_CurrentAttackInfos[i];
			if (info != null)
			{
				return info;
			}
		}
	}}.MV_getCurrentAttackInfo;
});

::ModularVanilla.QueueBucket.VeryLate.push(function() {
	::ModularVanilla.MH.hook("scripts/states/tactical_state", function(q) {
		// MV: Added
		// part of affordability preview system
		// Sets the preview movement of _activeEntity to the selected path. Does nothing if no path is selected.
		q.MV_updatePreviewMovement <- { function MV_updatePreviewMovement( _activeEntity )
		{
			if (this.m.CurrentActionState != ::Const.Tactical.ActionState.ComputePath || !::Tactical.getNavigator().HasValidPath)
				return;

			_activeEntity.MV_setPreviewMovementFromPath();
			if (_activeEntity.getPreviewMovement().Tiles == 0 && ::Tactical.TurnSequenceBar.m.ActiveEntityCostsPreview != null)
			{
				// The costs are still those of the previously selected path, or from when this path was affordable
				::Tactical.TurnSequenceBar.resetActiveEntityCostsPreview();
				_activeEntity.MV_setPreviewMovementFromPath();
			}
		}}.MV_updatePreviewMovement;

		// MV: Changed
		// part of affordability preview system
		// Vanilla only previews the costs of a path when at least one step is affordable. We set the preview movement for
		// every selected path, so that skills and mods know about it.
		q.computeEntityPath = @(__original) { function computeEntityPath( _activeEntity, _mouseEvent )
		{
			local ret = __original(_activeEntity, _mouseEvent);

			// A path is also selected if vanilla has rejected the clicked tile (e.g. it is undiscovered) and kept the previous path
			this.MV_updatePreviewMovement(_activeEntity);
			return ret;
		}}.computeEntityPath;

		// MV: Changed
		// part of affordability preview system
		q.executeEntityTravel = @(__original) { function executeEntityTravel( _activeEntity, _mouseEvent )
		{
			local ret = __original(_activeEntity, _mouseEvent);

			// Vanilla also calls this function when the path stays selected, e.g. after moving the camera by dragging
			if (this.m.CurrentActionState == ::Const.Tactical.ActionState.TravelPath)
			{
				_activeEntity.resetPreview();
			}
			else
			{
				// The path may no longer be affordable, e.g. after swapping an item with a keybind mod
				this.MV_updatePreviewMovement(_activeEntity);
				if (_activeEntity.isPreviewing())
				{
					// Compatibility patch for MSU affordability preview system: MSU's hook on this function always sets this to false
					_activeEntity.getSkills().m.IsPreviewing = true;
				}
			}

			return ret;
		}}.executeEntityTravel;

		// MV: Changed
		// part of affordability preview system
		q.executeEntitySkill = @(__original) { function executeEntitySkill( _activeEntity, _targetTile )
		{
			_activeEntity.resetPreview();
			return __original(_activeEntity, _targetTile);
		}}.executeEntitySkill;

		// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/590691400522293303/
		// Vanilla does not trigger a skill container update for bros after they have been removed
		// from the combat map. This can lead to lingering effects on bros after the combat. We fix
		// this by adding an extra update after the bros are removed from combat.
		q.onFinish = @(__original) { function onFinish()
		{
			__original();
			foreach (bro in ::World.getPlayerRoster().getAll())
			{
				bro.getSkills().update();
			}
		}}.onFinish;
	});
});
