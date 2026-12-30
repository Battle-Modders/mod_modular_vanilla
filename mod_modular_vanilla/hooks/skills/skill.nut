::ModularVanilla.QueueBucket.VeryLate.push(function() {
	::ModularVanilla.MH.hookTree("scripts/skills/skill", function(q) {
		// MV: Changed
		// part of affordability preview system
		// Cancel current action upon removal of skill. This "fixes" edge cases with
		// keybind mods that allow swapping items while previewing a skill which will be
		// removed upon swapping an equipped item.
		q.onRemoved = @(__original) { function onRemoved()
		{
			__original();
			if (this.getContainer().getActor().isPreviewing())
			{
				::Tactical.State.cancelCurrentAction();
			}
		}}.onRemoved;
	});
});

::ModularVanilla.MH.hook("scripts/skills/skill", function (q) {
	// MV: Modularized
	// VanillaFix: Use buildPropertiesForBeingHit instead of buildPropertiesForDefense (https://steamcommunity.com/app/365360/discussions/1/604154904653626253/)
	// Also rewrite the logic to be more accurate
		// - Use MV functions to calculate damage to keep things DRY
		// - Calculate accurate expected damage for body and head shots
		// - Run the same events as a real hit (onBeforeTargetHit of the attacker, onBeforeDamageReceived of the target's skills and items)
		//   inside a ::ModularVanilla.Simulation so that any state changes or effects in those events are discarded
	// TODO: Things like Split Man are not accounted for anywhere. Some kind of framework should be made for them?
	q.getExpectedDamage = @() { function getExpectedDamage( _target )
	{
		// The AI calls this function very often with the same skill and target (e.g. for every tile in ai_engage_melee)
		// so we cache the result until the next frame or until the state of the battle changes.
		local cache = ::ModularVanilla.Simulation.isActive() ? null : ::ModularVanilla.Simulation.getExpectedDamageCache();
		if (cache != null && this in cache && _target in cache[this])
		{
			return clone cache[this][_target];
		}

		// Simulate a body hit and a head hit. The simulation discards all changes made by the events called during them.
		local results = ::ModularVanilla.Simulation.run(function() {
			local body = this.MV_simulateHit(_target, ::Const.BodyPart.Body);
			local head = null;
			if (body.HeadshotChance != 0)
			{
				// Discard the changes of the body hit before simulating the head hit
				::ModularVanilla.Simulation.reset();
				head = this.MV_simulateHit(_target, ::Const.BodyPart.Head);
			}
			return [body, head];
		}.bindenv(this), [this.getContainer().getActor(), _target], [this, _target, this.getContainer(), _target.getSkills()]);

		local body = results[0];
		local head = results[1];
		local headshotChance = body.HeadshotChance;
		local armorDamage = 0;
		local hitpointDamage = 0;

		if (headshotChance != 100)
		{
			local ratioMult = (100 - headshotChance) / 100.0;
			armorDamage += body.ArmorDamage * ratioMult;
			hitpointDamage += body.HitpointDamage * ratioMult;
		}

		if (head != null)
		{
			local ratioMult = headshotChance / 100.0;
			armorDamage += head.ArmorDamage * ratioMult;
			hitpointDamage += head.HitpointDamage * ratioMult;
		}

		/*
		In vanilla the return has 4 parts:
			- ArmorDamage is the total amount of damage to armor inflicted
			- DirectDamage is the damage dealt to HP through armor
			- HitpointDamage is the additional damage dealt to HP (beyond DirectDamage) if the armor is fully destroyed
			- TotalDamage is the sum of all the 3 above
		Therefore the total inflicted HP damage is the sum of `HitpointDamage and DirectDamage`. And this is how it is used
		in various vanilla places where getExpectedDamage is called.

		Because MV_calcHitpointsDamageReceived returns the accurate total damage to hitpoints received, therefore we set the
		DirectDamage part of the return here to 0. In all places where vanilla uses getExpectedDamage then calculates the
		total hitpoints damage by doing `expectedDamage.HitpointDamage + expectedDamage.DirectDamage`. Therefore, even with
		our change of setting DirectDamage to 0, vanilla behavior in those cases will remain as expected.
		*/

		local ret = {
			ArmorDamage = armorDamage,
			DirectDamage = 0,
			HitpointDamage = hitpointDamage,
			TotalDamage = hitpointDamage + armorDamage
		};

		if (cache != null)
		{
			if (!(this in cache))
				cache[this] <- {};
			cache[this][_target] <- clone ret;
		}

		return ret;
	}}.getExpectedDamage;

	// MV: Added
	// Part of getExpectedDamage. Must be called inside a ::ModularVanilla.Simulation.
	// Runs the same steps as a real hit (skill.onScheduledTargetHit and actor.onDamageReceived) with the average damage
	// and the hit forced to _bodyPart and returns the damage the target would receive.
	q.MV_simulateHit <- { function MV_simulateHit( _target, _bodyPart )
	{
		local actor = this.getContainer().getActor();
		local p = this.getContainer().buildPropertiesForUse(this, _target);
		local d = _target.getSkills().buildPropertiesForDefense(actor, this);
		local headshotChance = p.getHitchance(::Const.BodyPart.Head);

		// Set the damage in the properties to the average damage so that our MV_getDamageXYZ functions always roll the average damage
		local damageRegularAvg = ::Math.floor((p.DamageRegularMin + p.DamageRegularMax * p.DamageTooltipMaxMult) * 0.5);
		p.DamageRegularMin = damageRegularAvg;
		p.DamageRegularMax = damageRegularAvg;

		// Force the hit to the given body part
		local otherBodyPart = _bodyPart == ::Const.BodyPart.Head ? ::Const.BodyPart.Body : ::Const.BodyPart.Head;
		p.HitChance[_bodyPart] = 100;
		p.HitChanceMult[_bodyPart] = 1.0;
		p.HitChance[otherBodyPart] = 0;
		p.HitChanceMult[otherBodyPart] = 0.0;

		// The MV_initHitInfo function initializes the hitinfo from the attacker's perspective only i.e. outgoing damage
		// just like in the vanilla skill.onScheduledTargetHit function
		local hitInfo = ::Const.Tactical.MV_initHitInfo(this, _target, p, d);

		// Make the simulated attack and hit available just like during a real attack.
		// The simulation removes them from the stacks again afterwards.
		local attackInfo = clone ::Const.Tactical.MV_AttackInfo;
		attackInfo.User = actor;
		attackInfo.Target = _target;
		attackInfo.PropertiesForUse = p;
		attackInfo.PropertiesForDefense = d;
		if (("State" in ::Tactical) && ::Tactical.State != null)
		{
			::Tactical.State.m.__MV_CurrentAttackInfos.push(attackInfo.weakref());
			::Tactical.State.m.__MV_CurrentHitInfos.push(hitInfo.weakref());
		}

		this.getContainer().onBeforeTargetHit(this, _target, hitInfo);
		_target.MV_prepareHitInfoForBeingHit(actor, this, hitInfo);

		// These MV functions calculate the accurate damage received based on extraction of the calculations in actor.onDamageReceived
		return {
			HeadshotChance = headshotChance,
			ArmorDamage = _target.MV_calcArmorDamageReceived(this, hitInfo),
			HitpointDamage = _target.MV_calcHitpointsDamageReceived(this, hitInfo)
		};
	}}.MV_simulateHit;

	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/796712966523236445/
	// Floating point precision problem can sometimes cause `ceil` to increase fatigue cost by 1
	// To fix this we round the value inside the `ceil` to 1 decimal place before ceiling it.
	// This is a copy of the vanilla function except this one change.
	q.getFatigueCost = @() { function getFatigueCost()
	{
		if (this.m.Container != null)
		{
			local containerProperties = this.m.Container.getActor().getCurrentProperties();
			local fatigueAdjust = containerProperties.FatigueOnSkillUse;
			local fatigueMultAdjust = 1.0;

			foreach( skill in containerProperties.SkillCostAdjustments )
			{
				if (skill.ID == this.getID())
				{
					if ("FatigueAdjust" in skill)
					{
						fatigueAdjust = fatigueAdjust + skill.FatigueAdjust;
					}

					if ("FatigueMultAdjust" in skill)
					{
						fatigueMultAdjust = fatigueMultAdjust * skill.FatigueMultAdjust;
					}
				}
			}

			// We round the value inside the `ceil` to 1 decimal place before ceiling it. We extract the calculation out into a new line for readability.
			local fatigueCost = this.m.FatigueCost * this.m.FatigueCostMult * containerProperties.FatigueEffectMult * fatigueMultAdjust + fatigueAdjust;
			return ::Math.max(0, ::Math.round(::Math.ceil(::MSU.Math.roundToDec(fatigueCost, 1))));
		}
		else
		{
			return this.m.FatigueCost;
		}
	}}.getFatigueCost;

	// MV: Added
	// Part of modularization of actor.setMoraleState
	q.MV_onMoraleStateChanged <- { function MV_onMoraleStateChanged( _oldState )
	{
	}}.MV_onMoraleStateChanged;

	// MV: Added
	// Part of skill.onScheduledTargetHit modularization.
	// But useful on its own as well.
	q.MV_getDamageRegular <- { function MV_getDamageRegular( _properties = null, _targetEntity = null )
	{
		if (_properties == null)
			_properties = this.getContainer().buildPropertiesForUse(this, _targetEntity);

		local damage = ::Math.rand(_properties.DamageRegularMin, _properties.DamageRegularMax) * _properties.DamageRegularMult;
		if (_targetEntity != null && _targetEntity.isPlacedOnMap() && !::MSU.isNull(this.getContainer()) && this.getContainer().getActor().isPlacedOnMap())
		{
			damage = ::Math.max(0, damage + this.getContainer().getActor().getTile().getDistanceTo(_targetEntity.getTile()) * _properties.DamageAdditionalWithEachTile);
		}
		return damage * _properties.DamageTotalMult * (this.isRanged() ? _properties.RangedDamageMult : _properties.MeleeDamageMult);
	}}.MV_getDamageRegular;

	// MV: Added
	// Part of skill.onScheduledTargetHit modularization.
	// But useful on its own as well.
	q.MV_getDamageArmor <- { function MV_getDamageArmor( _properties = null, _targetEntity = null )
	{
		if (_properties == null)
			_properties = this.getContainer().buildPropertiesForUse(this, _targetEntity);

		local damage = ::Math.rand(_properties.DamageRegularMin, _properties.DamageRegularMax) * _properties.DamageArmorMult;
		if (_targetEntity != null && _targetEntity.isPlacedOnMap() && !::MSU.isNull(this.getContainer()) && this.getContainer().getActor().isPlacedOnMap())
		{
			damage = ::Math.max(0, damage + this.getContainer().getActor().getTile().getDistanceTo(_targetEntity.getTile()) * _properties.DamageAdditionalWithEachTile);
		}
		return damage * _properties.DamageTotalMult * (this.isRanged() ? _properties.RangedDamageMult : _properties.MeleeDamageMult);
	}}.MV_getDamageArmor;

	// MV: Added
	// Part of skill.onScheduledTargetHit modularization.
	// But useful on its own as well.
	q.MV_getDamageDirect <- { function MV_getDamageDirect( _properties = null, _targetEntity = null )
	{
		if (_properties == null)
			_properties = this.getContainer().buildPropertiesForUse(this, _targetEntity);

		return ::Math.minf(1.0, _properties.DamageDirectMult * (this.getDirectDamage() + _properties.DamageDirectAdd + (this.isRanged() ? _properties.DamageDirectRangedAdd : _properties.DamageDirectMeleeAdd)));
	}}.MV_getDamageDirect;

	// MV: Added
	// Part of skill.attackEntity modularization.
	// But useful on its own as well.
	q.MV_getDiversionChance <- { function MV_getDiversionChance( _targetEntity, _propertiesForUse = null, _propertiesForDefense = null )
	{
		if (!this.m.IsRanged || this.m.MaxRangeBonus <= 1)
			return 0.0;

		local user = this.getContainer().getActor();
		local userTile = user.getTile();

		if (userTile.getDistanceTo(_targetEntity.getTile()) <= 1)
			return 0.0;

		if (this.Const.Tactical.Common.getBlockedTiles(userTile, _targetEntity.getTile(), user.getFaction(), true).len() != 0)
		{
			if (_propertiesForUse == null)
				_propertiesForUse = this.getContainer().buildPropertiesForUse(this, _targetEntity);

			return this.Const.Combat.RangedAttackBlockedChance * _propertiesForUse.RangedAttackBlockedChanceMult;
		}

		return 0.0;
	}}.MV_getDiversionChance;

	// MV: Added
	// Part of skill.attackEntity modularization.
	q.MV_getDiversionTarget <- { function MV_getDiversionTarget( _user, _targetEntity, _propertiesForUse = null )
	{
		if (_propertiesForUse == null)
			_propertiesForUse = this.getContainer().buildPropertiesForUse(this, _targetEntity);

		local blockedTiles = ::Const.Tactical.Common.getBlockedTiles(_user.getTile(), _targetEntity.getTile(), _user.getFaction());

		if (blockedTiles.len() != 0 && this.Math.rand(1, 100) <= this.Math.ceil(this.Const.Combat.RangedAttackBlockedChance * _propertiesForUse.RangedAttackBlockedChanceMult * 100))
		{
			return blockedTiles[this.Math.rand(0, blockedTiles.len() - 1)].getEntity();
		}
	}}.MV_getDiversionTarget;

	// MV: Added
	// Part of skill.attackEntity modularization.
	q.MV_printAttackToLog <- { function MV_printAttackToLog( _attackInfo )
	{
		this.Tactical.EventLog.log_newline();
		if (_attackInfo.IsAstray)
		{
			if (this.isUsingHitchance())
			{
				if (_attackInfo.Roll <= _attackInfo.ChanceToHit)
				{
					this.Tactical.EventLog.logEx(this.Const.UI.getColorizedEntityName(_attackInfo.User) + " uses " + this.getName() + " and the shot goes astray and hits " + this.Const.UI.getColorizedEntityName(_attackInfo.Target) + " (Chance: " + _attackInfo.ChanceToHit + ", Rolled: " + _attackInfo.Roll + ")");
				}
				else
				{
					this.Tactical.EventLog.logEx(this.Const.UI.getColorizedEntityName(_attackInfo.User) + " uses " + this.getName() + " and the shot goes astray and misses " + this.Const.UI.getColorizedEntityName(_attackInfo.Target) + " (Chance: " + _attackInfo.ChanceToHit + ", Rolled: " + _attackInfo.Roll + ")");
				}
			}
			else
			{
				this.Tactical.EventLog.logEx(this.Const.UI.getColorizedEntityName(_attackInfo.User) + " uses " + this.getName() + " and the shot goes astray and hits " + this.Const.UI.getColorizedEntityName(_attackInfo.Target));
			}
		}
		else if (this.isUsingHitchance())
		{
			if (_attackInfo.Roll <= _attackInfo.ChanceToHit)
			{
				this.Tactical.EventLog.logEx(this.Const.UI.getColorizedEntityName(_attackInfo.User) + " uses " + this.getName() + " and hits " + this.Const.UI.getColorizedEntityName(_attackInfo.Target) + " (Chance: " + _attackInfo.ChanceToHit + ", Rolled: " + _attackInfo.Roll + ")");
			}
			else
			{
				this.Tactical.EventLog.logEx(this.Const.UI.getColorizedEntityName(_attackInfo.User) + " uses " + this.getName() + " and misses " + this.Const.UI.getColorizedEntityName(_attackInfo.Target) + " (Chance: " + _attackInfo.ChanceToHit + ", Rolled: " + _attackInfo.Roll + ")");
			}
		}
		else
		{
			this.Tactical.EventLog.logEx(this.Const.UI.getColorizedEntityName(_attackInfo.User) + " uses " + this.getName() + " and hits " + this.Const.UI.getColorizedEntityName(_attackInfo.Target));
		}
	}}.MV_printAttackToLog;

	// MV: Added
	// Part of skill.attackEntity modularization.
	// TODO - this is temporary, will be moved to a modularization of shields
	q.MV_getShieldBonus <- { function MV_getShieldBonus( _entity )
	{
		local ret = 0;

		local shield = _entity.getItems().getItemAtSlot(this.Const.ItemSlot.Offhand);

		if (shield != null && shield.isItemType(this.Const.Items.ItemType.Shield))
		{
			ret = (this.m.IsRanged ? shield.getRangedDefense() : shield.getMeleeDefense()) * (_entity.getCurrentProperties().IsSpecializedInShields ? 1.25 : 1.0);

			if (_entity.getSkills().hasSkill("effects.shieldwall"))
			{
				ret = ret * 2;
			}
		}
		return ret;
	}}.MV_getShieldBonus;

	// MV: Added
	// Part of skill.attackEntity modularization.
	// This is meant to be the definitive function to use by modders for getting a skill's hitchance.
		// In vanilla the skill.getHitchance function is primarily a cosmetic function used to display the
		// hitchance in the hit factors tooltip.
		// Therefore, for ranged skills it "considers the chance of diversion" and shows the hit chance based on that.
		// Vanilla calculates the actual hit chance manually using mostly duplicate code directly inside skill.attackEntity
		// with the main difference being that the diversion chance is not considered.
		// So we implement our own MV_getHitchance function which has additional parameters for considering diversion
		// and we redirect the vanilla function to our modular function by default. This keeps things DRY.
	q.MV_getHitchance <- { function MV_getHitchance( _targetEntity, _considerDiversion = true, _propertiesForUse = null, _propertiesForDefense = null )
	{
		if (!_targetEntity.isAttackable())
		{
			return 0;
		}

		if (_propertiesForUse == null)
			_propertiesForUse = this.m.Container.buildPropertiesForUse(this, _targetEntity);

		if (!this.isUsingHitchance())
		{
			return 100;
		}

		local user = this.m.Container.getActor();

		if (_propertiesForDefense == null)
			_propertiesForDefense = _targetEntity.getSkills().buildPropertiesForDefense(user, this);

		local skill = this.m.IsRanged ? _propertiesForUse.RangedSkill * _propertiesForUse.RangedSkillMult : _propertiesForUse.MeleeSkill * _propertiesForUse.MeleeSkillMult;
		local defense = _targetEntity.getDefense(user, this, _propertiesForDefense);
		local levelDifference = _targetEntity.getTile().Level - user.getTile().Level;
		local distanceToTarget = user.getTile().getDistanceTo(_targetEntity.getTile());
		local toHit = skill - defense;

		if (this.m.IsRanged)
		{
			toHit = toHit + (distanceToTarget - this.m.MinRange) * _propertiesForUse.HitChanceAdditionalWithEachTile * _propertiesForUse.HitChanceWithEachTileMult;
		}

		if (levelDifference < 0)
		{
			toHit = toHit + this.Const.Combat.LevelDifferenceToHitBonus;
		}
		else
		{
			toHit = toHit + this.Const.Combat.LevelDifferenceToHitMalus * levelDifference;
		}

		toHit = toHit * _propertiesForUse.TotalAttackToHitMult;
		toHit = toHit + this.Math.max(0, 100 - toHit) * (1.0 - _propertiesForDefense.TotalDefenseToHitMult);

		local userTile = user.getTile();

		if (_considerDiversion)
		{
			toHit = ::Math.floor(toHit * (1.0 - this.MV_getDiversionChance(_targetEntity, _propertiesForUse, _propertiesForDefense)));
		}

		return this.Math.max(::Const.Combat.MV_HitChanceMin, this.Math.min(::Const.Combat.MV_HitChanceMax, toHit));
	}}.MV_getHitchance;

	// MV: Changed
	// See comment on MV_getHitchance
	q.getHitchance = @() { function getHitchance( _targetEntity )
	{
		return this.MV_getHitchance(_targetEntity);
	}}.getHitchance;

	// MV: Added
	// Part of skill.attackEntity modularization.
	q.MV_onAttackEntityHit <- { function MV_onAttackEntityHit( _attackInfo )
	{
		this.getContainer().setBusy(true);
		local distanceToTarget = _attackInfo.User.getTile().getDistanceTo(_attackInfo.Target.getTile());

		local info = {
			Skill = this,
			Container = this.getContainer(),
			User = _attackInfo.User,
			TargetEntity = _attackInfo.Target,
			Properties = _attackInfo.PropertiesForUse != null ? _attackInfo.PropertiesForUse : _attackInfo.User.buildPropertiesForUse(this, _attackInfo.Target),
			DefenderProperties = _attackInfo.PropertiesForDefense != null ? _attackInfo.PropertiesForDefense : _attackInfo.Target.buildPropertiesForDefense(_attackInfo.User, this),
			DistanceToTarget = distanceToTarget,
			MV_AttackInfo = _attackInfo // add a ref to it here so that it doesn't get nullified during a delayed onScheduledTargetHit e.g. for ranged attacks.
		};

		if (this.m.IsShowingProjectile && this.m.ProjectileType != 0 && distanceToTarget >= this.Const.Combat.SpawnProjectileMinDist && (!_attackInfo.User.isHiddenToPlayer() || !_attackInfo.Target.isHiddenToPlayer()))
		{
			local flip = !this.m.IsProjectileRotated && _attackInfo.Target.getPos().X > _attackInfo.User.getPos().X;
			local time = this.Tactical.spawnProjectileEffect(this.Const.ProjectileSprite[this.m.ProjectileType], _attackInfo.User.getTile(), _attackInfo.Target.getTile(), 1.0, this.m.ProjectileTimeScale, this.m.IsProjectileRotated, flip);
			this.Time.scheduleEvent(this.TimeUnit.Virtual, time, this.onScheduledTargetHit, info);

			if (this.m.SoundOnHit.len() != 0)
			{
				this.Time.scheduleEvent(this.TimeUnit.Virtual, time + this.m.SoundOnHitDelay, this.onPlayHitSound.bindenv(this), {
					Sound = this.m.SoundOnHit[this.Math.rand(0, this.m.SoundOnHit.len() - 1)],
					Pos = _attackInfo.Target.getPos()
				});
			}
		}
		else
		{
			// TODO: Perhaps tactical state should have a new `.onAttackMissed` function which can be called here
			// and these arena sounds can be triggered from there.
			if (this.m.SoundOnHit.len() != 0)
			{
				this.Sound.play(this.m.SoundOnHit[this.Math.rand(0, this.m.SoundOnHit.len() - 1)], this.Const.Sound.Volume.Skill * this.m.SoundVolume, _attackInfo.Target.getPos());
			}

			if (this.Tactical.State.getStrategicProperties() != null && this.Tactical.State.getStrategicProperties().IsArenaMode && _attackInfo.ChanceToHit <= 15)
			{
				this.Sound.play(this.Const.Sound.ArenaShock[this.Math.rand(0, this.Const.Sound.ArenaShock.len() - 1)], this.Const.Sound.Volume.Tactical * this.Const.Sound.Volume.Arena);
			}

			this.onScheduledTargetHit(info);
		}
	}}.MV_onAttackEntityHit;

	// MV: Added
	// Part of skill.attackEntity modularization.
	q.MV_onAttackEntityMissed <- { function MV_onAttackEntityMissed( _attackInfo )
	{
		local distanceToTarget = _attackInfo.User.getTile().getDistanceTo(_attackInfo.Target.getTile());
		local shield = _attackInfo.Target.getItems().getItemAtSlot(::Const.ItemSlot.Offhand);
		local shieldBonus = this.MV_getShieldBonus(_attackInfo.Target);

		_attackInfo.Target.onMissed(_attackInfo.User, this, this.m.IsShieldRelevant && shield != null && _attackInfo.Roll <= _attackInfo.ChanceToHit + shieldBonus * 2);
		this.m.Container.onTargetMissed(this, _attackInfo.Target);
		local prohibitDiversion = false;

		if (_attackInfo.AllowDiversion && this.m.IsRanged && !_attackInfo.User.isPlayerControlled() && this.Math.rand(1, 100) <= 25 && distanceToTarget > 2)
		{
			local targetTile = _attackInfo.Target.getTile();

			for (local i = 0; i < ::Const.Direction.COUNT; i++ )
			{
				if (targetTile.hasNextTile(i))
				{
					local tile = targetTile.getNextTile(i);
					if (!tile.IsEmpty && tile.IsOccupiedByActor && tile.getEntity().isAlliedWith(_attackInfo.User))
					{
						prohibitDiversion = true;
						break;
					}
				}
			}
		}

		// TODO: Everything from `local prohibitDiversion = false` to this if statement should be extracted into a new function e.g. `attackMissed_isGoingToDivert`
		if (!prohibitDiversion && _attackInfo.AllowDiversion && this.m.IsRanged && !(this.m.IsShieldRelevant && shield != null && _attackInfo.Roll <= _attackInfo.ChanceToHit + shieldBonus * 2) && distanceToTarget > 2)
		{
			this.divertAttack(_attackInfo.User, _attackInfo.Target);
		}
		// TODO: This should be extracted into a new `attackMissed_isGoingToHitShield` function
		else if (this.m.IsShieldRelevant && shield != null && _attackInfo.Roll <= _attackInfo.ChanceToHit + shieldBonus * 2)
		{
			// TODO: The contents of this if block should be extracted into a new `attackMissed_hitShield` function
			local info = {
				Skill = this,
				User = _attackInfo.User,
				TargetEntity = _attackInfo.Target,
				Shield = shield
			};

			if (this.m.IsShowingProjectile && this.m.ProjectileType != 0)
			{
				local divertTile = _attackInfo.Target.getTile();
				local flip = !this.m.IsProjectileRotated && _attackInfo.Target.getPos().X > _attackInfo.User.getPos().X;
				local time = 0;

				if (_attackInfo.User.getTile().getDistanceTo(divertTile) >= this.Const.Combat.SpawnProjectileMinDist)
				{
					time = this.Tactical.spawnProjectileEffect(this.Const.ProjectileSprite[this.m.ProjectileType], _attackInfo.User.getTile(), divertTile, 1.0, this.m.ProjectileTimeScale, this.m.IsProjectileRotated, flip);
				}

				this.Time.scheduleEvent(this.TimeUnit.Virtual, time, this.onShieldHit, info);
			}
			else
			{
				this.onShieldHit(info);
			}
		}
		// TODO: This should be extracted into a new `attackMissed_fullMiss` function
		else
		{
			if (this.m.SoundOnMiss.len() != 0)
			{
				this.Sound.play(this.m.SoundOnMiss[this.Math.rand(0, this.m.SoundOnMiss.len() - 1)], this.Const.Sound.Volume.Skill * this.m.SoundVolume, _attackInfo.Target.getPos());
			}

			if (this.m.IsShowingProjectile && this.m.ProjectileType != 0)
			{
				local divertTile = _attackInfo.Target.getTile();
				local flip = !this.m.IsProjectileRotated && _attackInfo.Target.getPos().X > _attackInfo.User.getPos().X;

				if (_attackInfo.User.getTile().getDistanceTo(divertTile) >= this.Const.Combat.SpawnProjectileMinDist)
				{
					this.Tactical.spawnProjectileEffect(this.Const.ProjectileSprite[this.m.ProjectileType], _attackInfo.User.getTile(), divertTile, 1.0, this.m.ProjectileTimeScale, this.m.IsProjectileRotated, flip);
				}
			}

			// TODO: Perhaps tactical state should have a new `.onAttackMissed` function which can be called here
			// and these arena sounds can be triggered from there.
			if (this.Tactical.State.getStrategicProperties() != null && this.Tactical.State.getStrategicProperties().IsArenaMode)
			{
				if (_attackInfo.ChanceToHit >= 90 || _attackInfo.Target.getHitpointsPct() <= 0.1)
				{
					this.Sound.play(this.Const.Sound.ArenaMiss[this.Math.rand(0, this.Const.Sound.ArenaBigMiss.len() - 1)], this.Const.Sound.Volume.Tactical * this.Const.Sound.Volume.Arena);
				}
				else if (this.Math.rand(1, 100) <= 20)
				{
					this.Sound.play(this.Const.Sound.ArenaMiss[this.Math.rand(0, this.Const.Sound.ArenaMiss.len() - 1)], this.Const.Sound.Volume.Tactical * this.Const.Sound.Volume.Arena);
				}
			}
		}
	}}.MV_onAttackEntityMissed;

	// MV: Added
	// Part of skill.attackEntity modularization.
	q.MV_onAttackRolled <- { function MV_onAttackRolled( _attackInfo )
	{
		if (("Assets" in this.World) && this.World.Assets != null && this.World.Assets.getCombatDifficulty() == 0)
		{
			if (_attackInfo.User.isPlayerControlled())
			{
				_attackInfo.Roll = this.Math.max(1, _attackInfo.Roll - 5);
			}
			else if (_attackInfo.Target.isPlayerControlled())
			{
				_attackInfo.Roll = this.Math.min(100, _attackInfo.Roll + 5);
			}
		}
	}}.MV_onAttackRolled;

	// MV: Added
	// Part of skill.attackEntity modularization.
	q.MV_doAttackShake <- { function MV_doAttackShake( _attackInfo )
	{
		if (this.m.IsDoingAttackMove && !_attackInfo.User.isHiddenToPlayer() && !_attackInfo.Target.isHiddenToPlayer())
		{
			this.Tactical.getShaker().cancel(_attackInfo.User);

			if (this.m.IsDoingForwardMove)
			{
				this.Tactical.getShaker().shake(_attackInfo.User, _attackInfo.Target.getTile(), 5);
			}
			else
			{
				local otherDir = _attackInfo.Target.getTile().getDirectionTo(_attackInfo.User.getTile());

				if (_attackInfo.User.getTile().hasNextTile(otherDir))
				{
					this.Tactical.getShaker().shake(_attackInfo.User, _attackInfo.User.getTile().getNextTile(otherDir), 6);
				}
			}
		}
	}}.MV_doAttackShake;

	// MV: Modularized
	// The logic has been extracted into several smaller functions.
	// A new MV_AttackInfo object is used and passed around to functions to carry and develop information about the attack.
	q.attackEntity = @() { function attackEntity( _user, _targetEntity, _allowDiversion = true )
	{
		if (_targetEntity != null && !_targetEntity.isAlive())
		{
			return false;
		}

		local attackInfo = clone ::Const.Tactical.MV_AttackInfo;
		::Tactical.State.m.__MV_CurrentAttackInfos.push(attackInfo.weakref());
		attackInfo.User = _user;
		attackInfo.Target = _targetEntity;
		attackInfo.AllowDiversion = _allowDiversion;

		local properties = this.m.Container.buildPropertiesForUse(this, _targetEntity);
		attackInfo.PropertiesForUse = properties;

		local userTile = _user.getTile();
		local astray = false;
		if (_allowDiversion && this.isRanged() && userTile.getDistanceTo(_targetEntity.getTile()) > 1)
		{
			local astrayTarget = this.MV_getDiversionTarget(_user, _targetEntity, properties);
			if (astrayTarget != null)
			{
				_allowDiversion = false;
				astray = true;
				_targetEntity = astrayTarget;

				attackInfo.AllowDiversion = false;
				attackInfo.IsAstray = true;
				attackInfo.Target = _targetEntity;
			}
		}

		if (!_targetEntity.isAttackable())
		{
			if (this.m.IsShowingProjectile && this.m.ProjectileType != 0)
			{
				local flip = !this.m.IsProjectileRotated && _targetEntity.getPos().X > _user.getPos().X;

				if (_user.getTile().getDistanceTo(_targetEntity.getTile()) >= this.Const.Combat.SpawnProjectileMinDist)
				{
					this.Tactical.spawnProjectileEffect(this.Const.ProjectileSprite[this.m.ProjectileType], _user.getTile(), _targetEntity.getTile(), 1.0, this.m.ProjectileTimeScale, this.m.IsProjectileRotated, flip);
				}
			}

			return false;
		}

		local defenderProperties = _targetEntity.getSkills().buildPropertiesForDefense(_user, this);
		attackInfo.PropertiesForDefense = defenderProperties;

		local defense = _targetEntity.getDefense(_user, this, defenderProperties);
		local levelDifference = _targetEntity.getTile().Level - _user.getTile().Level;
		local distanceToTarget = _user.getTile().getDistanceTo(_targetEntity.getTile());

		local toHit;
		if (!this.isUsingHitchance())
		{
			toHit = 100;
		}
		else if (!_targetEntity.isAbleToDie() && _targetEntity.getHitpoints() == 1)
		{
			toHit = 0;
		}
		else
		{
			toHit = this.MV_getHitchance(_targetEntity, false, properties, defenderProperties);

			if (this.m.IsRanged && !_allowDiversion && this.m.IsShowingProjectile)
			{
				toHit = this.Math.max(::Const.Combat.MV_HitChanceMin, this.Math.min(::Const.Combat.MV_HitChanceMax, toHit + ::Const.Combat.MV_DiversionHitChanceAdd));
				properties.DamageTotalMult *= ::Const.Combat.MV_DiversionDamageMult;
			}

			// if (defense > -100 && skill > -100)
			// {
			// 	toHit = this.Math.max(5, this.Math.min(95, toHit));
			// }
		}

		attackInfo.ChanceToHit = toHit;

		attackInfo.Roll = this.Math.rand(1, 100);

		this.MV_onAttackRolled(attackInfo);

		this.MV_doAttackShake(attackInfo);

		_targetEntity.onAttacked(_user);

		if (!_user.isHiddenToPlayer() && !_targetEntity.isHiddenToPlayer())
		{
			this.MV_printAttackToLog(attackInfo);
		}

		local isHit = attackInfo.Roll <= attackInfo.ChanceToHit;

		// MV: Changed
		// Vanilla uses CurrentProperties here but we use defenderProperties
		// This allows skills to modify RerollDefenseChance during onBeingAttacked
		if (isHit && this.Math.rand(1, 100) <= defenderProperties.RerollDefenseChance)
		{
			attackInfo.Roll = ::Math.rand(1, 100);
			isHit = attackInfo.Roll <= attackInfo.ChanceToHit;
		}

		if (isHit)
		{
			this.MV_onAttackEntityHit(attackInfo);
			return true;
		}
		else
		{
			this.MV_onAttackEntityMissed(attackInfo);
			return false;
		}
	}}.attackEntity;

	// MV: Modularized
	q.onScheduledTargetHit = @() { function onScheduledTargetHit( _info )
	{
		_info.Container.setBusy(false);

		if (!_info.TargetEntity.isAlive())
		{
			return;
		}

		// MV: Extracted the initialization and calculation of HitInfo into a new function
		local hitInfo = ::Const.Tactical.MV_initHitInfo(this, _info.TargetEntity, _info.Properties, _info.DefenderProperties);

		_info.Container.onBeforeTargetHit(_info.Skill, _info.TargetEntity, hitInfo);
		local pos = _info.TargetEntity.getPos();
		local hasArmorHitSound = _info.TargetEntity.getItems().getAppearance().ImpactSound[hitInfo.BodyPart].len() != 0;
		_info.TargetEntity.onDamageReceived(_info.User, _info.Skill, hitInfo);

		if (hitInfo.DamageInflictedHitpoints >= this.Const.Combat.PlayHitSoundMinDamage)
		{
			if (this.m.SoundOnHitHitpoints.len() != 0)
			{
				this.Sound.play(this.m.SoundOnHitHitpoints[this.Math.rand(0, this.m.SoundOnHitHitpoints.len() - 1)], this.Const.Sound.Volume.Skill * this.m.SoundVolume, pos);
			}
		}

		if (hitInfo.DamageInflictedHitpoints == 0 && hitInfo.DamageInflictedArmor >= this.Const.Combat.PlayHitSoundMinDamage)
		{
			if (this.m.SoundOnHitArmor.len() != 0)
			{
				this.Sound.play(this.m.SoundOnHitArmor[this.Math.rand(0, this.m.SoundOnHitArmor.len() - 1)], this.Const.Sound.Volume.Skill * this.m.SoundVolume, pos);
			}
		}

		if (typeof _info.User == "instance" && _info.User.isNull() || !_info.User.isAlive() || _info.User.isDying())
		{
			return;
		}

		_info.Container.onTargetHit(_info.Skill, _info.TargetEntity, hitInfo.BodyPart, hitInfo.DamageInflictedHitpoints, hitInfo.DamageInflictedArmor);
		_info.User.getItems().onDamageDealt(_info.TargetEntity, this, hitInfo);

		if (hitInfo.DamageInflictedHitpoints >= this.Const.Combat.SpawnBloodMinDamage && !_info.Skill.isRanged() && (_info.TargetEntity.getBloodType() == this.Const.BloodType.Red || _info.TargetEntity.getBloodType() == this.Const.BloodType.Dark))
		{
			_info.User.addBloodied();
			local item = _info.User.getItems().getItemAtSlot(this.Const.ItemSlot.Mainhand);

			if (item != null && item.isItemType(this.Const.Items.ItemType.MeleeWeapon))
			{
				item.setBloodied(true);
			}
		}
	}}.onScheduledTargetHit;

	// MV: Added
	// Can be used to modify the result of behavior.queryTargetValue
	// Must return the new value
	q.getQueryTargetValueMult <- { function getQueryTargetValueMult( _entity, _target, _skill )
	{
		return 1.0;
	}}.getQueryTargetValueMult;

	q.onCostsPreview <- { function onCostsPreview( _costsPreview )
	{
	}}.onCostsPreview;
});


::ModularVanilla.QueueBucket.VeryLate.push(function() {
	::ModularVanilla.MH.hook("scripts/skills/skill", function(q) {
		// MV: Changed
		// part of affordability preview system
		q.getCostString = @(__original) { function getCostString()
		{
			if (!this.getContainer().getActor().isPreviewing() || ::getModSetting("mod_msu", "ExpandedSkillTooltips").getValue() == false)
				return __original();

			return this.getContainer().MV_runBetweenPreviewUpdates(__original, this);

			// TODO: Hook the js side to work properly with animations of skills which aren't usable
			// otherwise currently this isUsable thing doesn't work as intended
			// i.e. preview_unusable skills don't show disabled icon when previewing
			// local isUsablePreview = this.isUsable();

			// if (!isUsablePreview)
			// {
			// 	ret = ::MSU.String.replace(ret, "after ", "and will [color=" + ::Const.UI.Color.NegativeValue + "]not be usable[/color] after ");
			// }
		}}.getCostString;
	});
});
