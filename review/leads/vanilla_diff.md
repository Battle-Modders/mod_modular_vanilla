# Substantial replacements against vanilla

Normalized diff: `-` only in vanilla, `+` only in MV. Leads, not findings: code moved into `MV_` functions shows as removed.

## entity/tactical/actor :: onDamageReceived

MV `mod_modular_vanilla/hooks/entity/tactical/actor.nut:303`, vanilla `scripts/entity/tactical/actor.nut:1465`; 155 vanilla lines, 116 differing lines

```diff
@@ -1 +1,2 @@
+Tactical.State.m.__MV_CurrentHitInfos.push(_hitInfo.weakref());
 if(!isAlive()||!isPlacedOnMap())
@@ -10,32 +11,15 @@
 getTile().addVisibilityForCurrentEntity();
-if(m.CurrentProperties.IsImmuneToCriticals||m.CurrentProperties.IsImmuneToHeadshots)
+if(getCurrentProperties().IsImmuneToCriticals||getCurrentProperties().IsImmuneToHeadshots)
 _hitInfo.BodyDamageMult=1.0;
 localp=getSkills().buildPropertiesForBeingHit(_attacker,_skill,_hitInfo);
-m.Items.onBeforeDamageReceived(_attacker,_skill,_hitInfo,p);
-localdmgMult=p.DamageReceivedTotalMult;
-if(_skill!=null)
-dmgMult=dmgMult*(_skill.isRanged()?p.DamageReceivedRangedMult:p.DamageReceivedMeleeMult);
-_hitInfo.DamageRegular-=p.DamageRegularReduction;
-_hitInfo.DamageArmor-=p.DamageArmorReduction;
-_hitInfo.DamageRegular*=p.DamageReceivedRegularMult*dmgMult;
-_hitInfo.DamageArmor*=p.DamageReceivedArmorMult*dmgMult;
-localarmor=0;
-localarmorDamage=0;
-if(_hitInfo.DamageDirect<1.0)
-armor=p.Armor[_hitInfo.BodyPart]*p.ArmorMult[_hitInfo.BodyPart];
-armorDamage=Math.min(armor,_hitInfo.DamageArmor);
-armor=armor-armorDamage;
-_hitInfo.DamageInflictedArmor=Math.max(0,armorDamage);
-_hitInfo.DamageFatigue*=p.FatigueEffectMult;
-m.Fatigue=Math.min(getFatigueMax(),Math.round(m.Fatigue+_hitInfo.DamageFatigue*p.FatigueReceivedPerHitMult*m.CurrentProperties.FatigueLossOnAnyAttackMult));
-localdamage=0;
-damage=damage+Math.maxf(0.0,_hitInfo.DamageRegular*_hitInfo.DamageDirect*p.DamageReceivedDirectMult-armor*Const.Combat.ArmorDirectDamageMitigationMult);
-if(armor<=0||_hitInfo.DamageDirect>=1.0)
-damage=damage+Math.max(0,_hitInfo.DamageRegular*Math.maxf(0.0,1.0-_hitInfo.DamageDirect*p.DamageReceivedDirectMult)-armorDamage);
-damage=damage*_hitInfo.BodyDamageMult;
-damage=Math.max(0,Math.max(Math.round(damage),Math.min(Math.round(_hitInfo.DamageMinimum),Math.round(_hitInfo.DamageMinimum*p.DamageReceivedTotalMult))));
-_hitInfo.DamageInflictedHitpoints=damage;
+_hitInfo.MV_PropertiesForBeingHit=p;
+getItems().onBeforeDamageReceived(_attacker,_skill,_hitInfo,p);
+MV_calcArmorDamageReceived(_skill,_hitInfo);
+MV_calcHitpointsDamageReceived(_skill,_hitInfo);
+setFatigue(Math.min(getFatigueMax(),Math.round(getFatigue()+MV_calcFatigueDamageReceived(_skill,_hitInfo))));
 getSkills().onDamageReceived(_attacker,_hitInfo.DamageInflictedHitpoints,_hitInfo.DamageInflictedArmor);
+localdamage=_hitInfo.DamageInflictedHitpoints;
+localarmorDamage=_hitInfo.DamageInflictedArmor;
 if(armorDamage>0&&!isHiddenToPlayer()&&_hitInfo.IsPlayingArmorSound)
-localarmorHitSound=m.Items.getAppearance().ImpactSound[_hitInfo.BodyPart];
+localarmorHitSound=getItems().getAppearance().ImpactSound[_hitInfo.BodyPart];
 if(armorHitSound.len()>0)
@@ -45,40 +29,22 @@
 if(damage>0)
-if(!m.IsAbleToDie&&damage>=m.Hitpoints)
-m.Hitpoints=1;
+if(!m.IsAbleToDie&&damage>=getHitpoints())
+setHitpoints(1);
 else
-m.Hitpoints=Math.round(m.Hitpoints-damage);
-if(m.Hitpoints<=0)
-locallorekeeperPotionEffect=getSkills().getSkillByID("effects.lorekeeper_potion");
-if(lorekeeperPotionEffect!=null&&(!lorekeeperPotionEffect.isSpent()||lorekeeperPotionEffect.getLastFrameUsed()==Time.getFrame()))
-getSkills().removeByType(Const.SkillType.DamageOverTime);
-m.Hitpoints=getHitpointsMax();
-lorekeeperPotionEffect.setSpent(true);
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"isrebornbythepoweroftheLorekeeper!");
-else
-localnineLivesSkill=getSkills().getSkillByID("perk.nine_lives");
-if(nineLivesSkill!=null&&(!nineLivesSkill.isSpent()||nineLivesSkill.getLastFrameUsed()==Time.getFrame()))
-getSkills().removeByType(Const.SkillType.DamageOverTime);
-m.Hitpoints=Math.rand(11,15);
-nineLivesSkill.setSpent(true);
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"hasninelives!");
+setHitpoints(Math.round(getHitpoints()-damage));
+if(getHitpoints()<=0)
+MV_onBeforeDeathConfirmed(_attacker,_skill,_hitInfo);
 localfatalityType=Const.FatalityType.None;
-if(m.Hitpoints<=0)
+if(getHitpoints()<=0)
 m.IsDying=true;
-if(_skill!=null)
-if(_skill.getChanceDecapitate()>=100||_hitInfo.BodyPart==Const.BodyPart.Head&&Math.rand(1,100)<=_skill.getChanceDecapitate()*_hitInfo.FatalityChanceMult)
-fatalityType=Const.FatalityType.Decapitated;
-elseif(_skill.getChanceSmash()>=100||_hitInfo.BodyPart==Const.BodyPart.Head&&Math.rand(1,100)<=_skill.getChanceSmash()*_hitInfo.FatalityChanceMult)
-fatalityType=Const.FatalityType.Smashed;
-elseif(_skill.getChanceDisembowel()>=100||_hitInfo.BodyPart==Const.BodyPart.Body&&Math.rand(1,100)<=_skill.getChanceDisembowel()*_hitInfo.FatalityChanceMult)
-fatalityType=Const.FatalityType.Disemboweled;
+fatalityType=MV_getFatalityType(_skill,_hitInfo);
 if(_hitInfo.DamageDirect<1.0)
 localoverflowDamage=_hitInfo.DamageArmor;
-if(m.BaseProperties.Armor[_hitInfo.BodyPart]!=0)
-overflowDamage=overflowDamage-m.BaseProperties.Armor[_hitInfo.BodyPart]*m.BaseProperties.ArmorMult[_hitInfo.BodyPart];
-localnewArmor=m.BaseProperties.Armor[_hitInfo.BodyPart]*p.ArmorMult[_hitInfo.BodyPart]-_hitInfo.DamageArmor;
-newArmor=newArmor/p.ArmorMult[_hitInfo.BodyPart];
-m.BaseProperties.Armor[_hitInfo.BodyPart]=Math.max(0,newArmor);
+if(getBaseProperties().Armor[_hitInfo.BodyPart]!=0)
+overflowDamage-=getBaseProperties().Armor[_hitInfo.BodyPart]*getBaseProperties().ArmorMult[_hitInfo.BodyPart];
+localnewArmor=getBaseProperties().Armor[_hitInfo.BodyPart]*p.ArmorMult[_hitInfo.BodyPart]-_hitInfo.DamageArmor;
+newArmor/=p.ArmorMult[_hitInfo.BodyPart];
+getBaseProperties().Armor[_hitInfo.BodyPart]=Math.max(0,newArmor);
 Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'sarmorishitfor[b]"+Math.floor(_hitInfo.DamageArmor)+"[/b]damage");
 if(overflowDamage>0)
-m.Items.onDamageReceived(overflowDamage,fatalityType,_hitInfo.BodyPart==Const.BodyPart.Body?Const.ItemSlot.Body:Const.ItemSlot.Head,_attacker);
+getItems().onDamageReceived(overflowDamage,fatalityType,_hitInfo.BodyPart==Const.BodyPart.Body?Const.ItemSlot.Body:Const.ItemSlot.Head,_attacker);
 if(getFaction()==Const.Faction.Player&&_attacker!=null&&_attacker.isAlive())
@@ -96,3 +62,3 @@
 spawnBloodDecals(getTile());
-if(m.Hitpoints<=0)
+if(getHitpoints()<=0)
 spawnBloodDecals(getTile());
@@ -109,33 +75,13 @@
 Sound.play(Const.Sound.ArenaHit[Math.rand(0,Const.Sound.ArenaHit.len()-1)],Const.Sound.Volume.Tactical*Const.Sound.Volume.Arena);
-if(m.CurrentProperties.IsAffectedByInjuries&&m.IsAbleToDie&&damage>=Const.Combat.InjuryMinDamage&&m.CurrentProperties.ThresholdToReceiveInjuryMult!=0&&_hitInfo.InjuryThresholdMult!=0&&_hitInfo.Injuries!=null)
-localpotentialInjuries=[];
-localbonus=_hitInfo.BodyPart==Const.BodyPart.Head?1.25:1.0;
-foreach(injin_hitInfo.Injuries)
-if(inj.Threshold*_hitInfo.InjuryThresholdMult*Const.Combat.InjuryThresholdMult*m.CurrentProperties.ThresholdToReceiveInjuryMult*bonus<=damage/(getHitpointsMax()*1.0))
-if(!getSkills().hasSkill(inj.ID)&&m.ExcludedInjuries.find(inj.ID)==null)
-potentialInjuries.push(inj.Script);
-localappliedInjury=false;
-while(potentialInjuries.len()!=0)
-localr=Math.rand(0,potentialInjuries.len()-1);
-localinjury=new("scripts/skills/"+potentialInjuries[r]);
-if(injury.isValid(this))
-getSkills().add(injury);
-if(isPlayerControlled()&&isKindOf(this,"player"))
-worsenMood(Const.MoodChange.Injury,"Sufferedaninjury");
-if(("State"inWorld)&&World.State!=null&&World.Ambitions.hasActiveAmbition()&&World.Ambitions.getActiveAmbition().getID()=="ambition.oath_of_sacrifice")
-World.Statistics.getFlags().increment("OathtakersInjuriesSuffered");
+if(getCurrentProperties().IsAffectedByInjuries&&m.IsAbleToDie&&damage>=Const.Combat.InjuryMinDamage&&getCurrentProperties().ThresholdToReceiveInjuryMult!=0&&_hitInfo.InjuryThresholdMult!=0&&_hitInfo.Injuries!=null)
+localinjury=MV_applyInjury(_skill,_hitInfo);
+if(injury==null)
+if(damage>0&&!isHiddenToPlayer())
+Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damage");
+else
 if(isPlayerControlled()||!isHiddenToPlayer())
 Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damageandsuffers"+injury.getNameOnly()+"!");
-appliedInjury=true;
-break;
-else
-potentialInjuries.remove(r);
-if(!appliedInjury)
-if(damage>0&&!isHiddenToPlayer())
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damage");
 elseif(damage>0&&!isHiddenToPlayer())
 Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damage");
-if(m.MoraleState!=Const.MoraleState.Ignore&&damage>=Const.Morale.OnHitMinDamage&&getCurrentProperties().IsAffectedByLosingHitpoints)
-if(!isPlayerControlled()||!getSkills().hasSkill("effects.berserker_mushrooms"))
-checkMorale(-1,Const.Morale.OnHitBaseDifficulty*(1.0-getHitpoints()/getHitpointsMax())-(_attacker!=null&&_attacker.getID()!=getID()?_attacker.getCurrentProperties().ThreatOnHit:0),Const.MoraleCheckType.Default,"",true);
+MV_checkMoraleOnDamageReceived(_skill,_attacker,_hitInfo);
 getSkills().onAfterDamageReceived();
```

## entity/tactical/actor :: onMovementFinish

MV `mod_modular_vanilla/hooks/entity/tactical/actor.nut:585`, vanilla `scripts/entity/tactical/actor.nut:2585`; 46 vanilla lines, 23 differing lines

```diff
@@ -1,3 +1,3 @@
 m.IsMoving=true;
-updateVisibility(_tile,m.CurrentProperties.getVision(),getFaction());
+updateVisibility(_tile,getCurrentProperties().getVision(),getFaction());
 if(Tactical.TurnSequenceBar.getActiveEntity()!=null&&Tactical.TurnSequenceBar.getActiveEntity().getID()!=getID())
@@ -13,20 +13,3 @@
 localnumOfEnemiesAdjacentToMe=_tile.getZoneOfControlCountOtherThan(getAlliedFactions());
-if(m.CurrentMovementType==Const.Tactical.MovementType.Default)
-if(m.MoraleState!=Const.MoraleState.Fleeing)
-for(locali=0;i!=6;i=++i)
-if(!_tile.hasNextTile(i))
-else
-localotherTile=_tile.getNextTile(i);
-if(!otherTile.IsOccupiedByActor)
-else
-localotherActor=otherTile.getEntity();
-localnumEnemies=otherTile.getZoneOfControlCountOtherThan(otherActor.getAlliedFactions());
-if(otherActor.m.MaxEnemiesThisTurn<numEnemies&&!otherActor.isAlliedWith(this))
-localdifficulty=Math.maxf(10.0,50.0-getXPValue()*0.1);
-otherActor.checkMorale(-1,difficulty);
-otherActor.m.MaxEnemiesThisTurn=numEnemies;
-elseif(m.CurrentMovementType==Const.Tactical.MovementType.Involuntary)
-if(m.MaxEnemiesThisTurn<numOfEnemiesAdjacentToMe)
-localdifficulty=40.0;
-checkMorale(-1,difficulty);
+MV_checkMoraleOnMovementFinish(_tile);
 m.CurrentMovementType=Const.Tactical.MovementType.Default;
@@ -43,3 +26,3 @@
 getSkills().onMovementFinished();
-m.Items.onMovementFinished();
+getItems().onMovementFinished();
 setDirty(true);
```

## entity/tactical/actor :: setMoraleState

MV `mod_modular_vanilla/hooks/entity/tactical/actor.nut:659`, vanilla `scripts/entity/tactical/actor.nut:2845`; 19 vanilla lines, 20 differing lines

```diff
@@ -1,16 +1,16 @@
+while(getCurrentProperties().MV_ForbiddenMoraleStates.find(_m)!=null&&_m!=getMoraleState())
+if(_m>getMoraleState())
+_m--
+else
+_m++;
 if(m.MoraleState==_m)
 return;
-if(_m==Const.MoraleState.Fleeing)
-getSkills().removeByID("effects.shieldwall");
-getSkills().removeByID("effects.spearwall");
-getSkills().removeByID("effects.riposte");
-getSkills().removeByID("effects.return_favor");
-getSkills().removeByID("effects.indomitable");
+localoldMoraleState=m.MoraleState;
 m.MoraleState=_m;
 localmorale=getSprite("morale");
-if(Const.MoraleStateBrush[m.MoraleState].len()!=0)
-if(m.MoraleState==Const.MoraleState.Confident)
+if(Const.MoraleStateBrush[_m].len()!=0)
+if(_m==Const.MoraleState.Confident)
 morale.setBrush(m.ConfidentMoraleBrush);
 else
-morale.setBrush(Const.MoraleStateBrush[m.MoraleState]);
+morale.setBrush(Const.MoraleStateBrush[_m]);
 morale.Visible=true;
@@ -18,2 +18,2 @@
 morale.Visible=false;
-getSkills().update();
+getSkills().MV_onMoraleStateChanged(oldMoraleState);
```

## entity/tactical/actor :: checkMorale

MV `mod_modular_vanilla/hooks/entity/tactical/actor.nut:797`, vanilla `scripts/entity/tactical/actor.nut:2885`; 100 vanilla lines, 87 differing lines

```diff
@@ -2,17 +2,11 @@
 returnfalse;
-if(m.MoraleState==Const.MoraleState.Ignore)
+if(!MV_isMoraleCheckValid(_change,_type))
 returnfalse;
-if(_change>0&&m.MoraleState==Const.MoraleState.Confident)
-returnfalse;
-if(_change<0&&m.MoraleState==Const.MoraleState.Fleeing)
-returnfalse;
-if(_change>0&&m.MoraleState>=m.MaxMoraleState)
-returnfalse;
-if(_change==1&&m.MoraleState==Const.MoraleState.Fleeing)
-returnfalse;
-localmyTile=getTile();
-if(isPlayerControlled()&&_change>0&&(myTile.SquareCoords.X==0||myTile.SquareCoords.Y==0||myTile.SquareCoords.X==31||myTile.SquareCoords.Y==31))
-returnfalse;
-_difficulty=_difficulty*getCurrentProperties().MoraleEffectMult;
-localbravery=(getBravery()+getCurrentProperties().MoraleCheckBravery[_type])*getCurrentProperties().MoraleCheckBraveryMult[_type];
+localbravery=getBravery()+getCurrentProperties().MoraleCheckBravery[_type];
+localmult=getCurrentProperties().MoraleCheckBraveryMult[_type];
+foreach(callbackingetCurrentProperties().MV_MoraleCheckBraveryCallbacks)
+localresult=callback(_change,_type);
+bravery+=result.Add;
+mult*=result.Mult;
+bravery*=mult;
 if(bravery>500)
@@ -22,27 +16,16 @@
 returntrue;
-localnumOpponentsAdjacent=0;
-localnumAlliesAdjacent=0;
-localthreatBonus=0;
-for(locali=0;i!=6;i=++i)
-if(!myTile.hasNextTile(i))
-else
-localtile=myTile.getNextTile(i);
-if(tile.IsOccupiedByActor&&tile.getEntity().getMoraleState()!=Const.MoraleState.Fleeing)
-if(tile.getEntity().isAlliedWith(this))
-numAlliesAdjacent=++numAlliesAdjacent;
-else
-numOpponentsAdjacent=++numOpponentsAdjacent;
-threatBonus=threatBonus+tile.getEntity().getCurrentProperties().Threat;
+_difficulty*=getCurrentProperties().MoraleEffectMult;
+localchance=Math.minf(95,bravery+_difficulty-MV_getMoraleCheckThreat(_change,_type)+MV_getMoraleCheckSupport(_change,_type));
 if(_change>0)
-if(Math.rand(1,100)>Math.minf(95,bravery+_difficulty-numOpponentsAdjacent*Const.Morale.OpponentsAdjacentMult-threatBonus))
-if(Math.rand(1,100)>m.CurrentProperties.RerollMoraleChance||Math.rand(1,100)>Math.minf(95,bravery+_difficulty-numOpponentsAdjacent*Const.Morale.OpponentsAdjacentMult-threatBonus))
+if(Math.rand(1,100)>chance)
+if(Math.rand(1,100)>m.CurrentProperties.RerollMoraleChance||Math.rand(1,100)>chance)
 returnfalse;
 elseif(_change<0)
-if(Math.rand(1,100)<=Math.minf(95,bravery+_difficulty-numOpponentsAdjacent*Const.Morale.OpponentsAdjacentMult+numAlliesAdjacent*Const.Morale.AlliesAdjacentMult-threatBonus))
+if(Math.rand(1,100)<=chance)
 returnfalse;
-if(Math.rand(1,100)<=m.CurrentProperties.RerollMoraleChance&&Math.rand(1,100)<=Math.minf(95,bravery+_difficulty-numOpponentsAdjacent*Const.Morale.OpponentsAdjacentMult+numAlliesAdjacent*Const.Morale.AlliesAdjacentMult-threatBonus))
+if(Math.rand(1,100)<=m.CurrentProperties.RerollMoraleChance&&Math.rand(1,100)<=chance)
 returnfalse;
-elseif(Math.rand(1,100)<=Math.minf(95,bravery+_difficulty-numOpponentsAdjacent*Const.Morale.OpponentsAdjacentMult+numAlliesAdjacent*Const.Morale.AlliesAdjacentMult-threatBonus))
+elseif(Math.rand(1,100)<=chance)
 returntrue;
-elseif(Math.rand(1,100)<=m.CurrentProperties.RerollMoraleChance&&Math.rand(1,100)<=Math.minf(95,bravery+_difficulty-numOpponentsAdjacent*Const.Morale.OpponentsAdjacentMult+numAlliesAdjacent*Const.Morale.AlliesAdjacentMult-threatBonus))
+elseif(Math.rand(1,100)<=m.CurrentProperties.RerollMoraleChance&&Math.rand(1,100)<=chance)
 returntrue;
@@ -50,7 +33,12 @@
 returnfalse;
-localoldMoraleState=m.MoraleState;
-m.MoraleState=Math.min(Const.MoraleState.Confident,Math.max(0,m.MoraleState+_change));
+localoldMoraleState=getMoraleState();
+localforbiddenStates=getCurrentProperties().MV_ForbiddenMoraleStates;
+localmoraleStates=MSU.Table.values(Const.MoraleState).filter(@(_,_s)forbiddenStates.find(_s)==null||_s==oldMoraleState);
+moraleStates.sort();
+localnewState=moraleStates[Math.max(0,Math.min(moraleStates.len()-1,moraleStates.find(oldMoraleState)+_change))];
+newState=Math.min(Const.MoraleState.Confident,newState);
+setMoraleState(newState);
+if(oldMoraleState==getMoraleState())
+returntrue;
 m.FleeingRounds=0;
-if(m.MoraleState==Const.MoraleState.Confident&&oldMoraleState!=Const.MoraleState.Confident&&("State"inWorld)&&World.State!=null&&World.Ambitions.hasActiveAmbition()&&World.Ambitions.getActiveAmbition().getID()=="ambition.oath_of_camaraderie")
-World.Statistics.getFlags().increment("OathtakersBrosConfident");
 if(oldMoraleState==Const.MoraleState.Fleeing&&m.IsActingEachTurn)
@@ -62,23 +50,7 @@
 Tactical.EventLog.log(Const.UI.getColorizedEntityName(this)+"hasrallied");
-elseif(m.MoraleState==Const.MoraleState.Fleeing)
-setZoneOfControl(getTile(),hasZoneOfControl());
-getSkills().removeByID("effects.shieldwall");
-getSkills().removeByID("effects.spearwall");
-getSkills().removeByID("effects.riposte");
-getSkills().removeByID("effects.return_favor");
-getSkills().removeByID("effects.indomitable");
-localmorale=getSprite("morale");
-if(Const.MoraleStateBrush[m.MoraleState].len()!=0)
-if(m.MoraleState==Const.MoraleState.Confident)
-morale.setBrush(m.ConfidentMoraleBrush);
-else
-morale.setBrush(Const.MoraleStateBrush[m.MoraleState]);
-morale.Visible=true;
-else
-morale.Visible=false;
 if(isPlayerControlled()||!isHiddenToPlayer())
 if(_noNewLine)
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+Const.MoraleStateEvent[m.MoraleState]);
+Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+Const.MoraleStateEvent[getMoraleState()]);
 else
-Tactical.EventLog.log(Const.UI.getColorizedEntityName(this)+Const.MoraleStateEvent[m.MoraleState]);
+Tactical.EventLog.log(Const.UI.getColorizedEntityName(this)+Const.MoraleStateEvent[getMoraleState()]);
 if(_showIconBeforeMoraleIcon!="")
@@ -89,7 +61,6 @@
 Tactical.spawnIconEffect(Const.Morale.MoraleDownIcon,getTile(),Const.Tactical.Settings.SkillIconOffsetX,Const.Tactical.Settings.SkillIconOffsetY,Const.Tactical.Settings.SkillIconScale,Const.Tactical.Settings.SkillIconFadeInDuration,Const.Tactical.Settings.SkillIconStayDuration,Const.Tactical.Settings.SkillIconFadeOutDuration,Const.Tactical.Settings.SkillIconMovement);
-getSkills().update();
 setDirty(true);
-if(m.MoraleState==Const.MoraleState.Fleeing&&Tactical.TurnSequenceBar.getActiveEntity()!=this)
+if(getMoraleState()==Const.MoraleState.Fleeing&&Tactical.TurnSequenceBar.getActiveEntity()!=this)
 Tactical.TurnSequenceBar.pushEntityBack(getID());
-if(m.MoraleState==Const.MoraleState.Fleeing)
+if(getMoraleState()==Const.MoraleState.Fleeing)
 localactors=Tactical.Entities.getInstancesOfFaction(getFaction());
```

## entity/tactical/enemies/lindwurm_tail :: getSkills

MV `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:9`, vanilla `scripts/entity/tactical/actor.nut:116`; 1 vanilla lines, 2 differing lines

```diff
@@ -1 +1 @@
-returngetSkills();
+returnm.__MV_IsDuringOnDamageReceived&&getBody()!=null?getBody().getSkills():getSkills();
```

## entity/tactical/enemies/lindwurm_tail :: onDamageReceived

MV `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:23`, vanilla `scripts/entity/tactical/enemies/lindwurm_tail.nut:182`; 115 vanilla lines, 121 differing lines

```diff
@@ -1,115 +1,10 @@
-if(!isAlive())
-return0;
-if(_hitInfo.DamageRegular==0&&_hitInfo.DamageArmor==0)
-return0;
 _hitInfo.BodyPart=Const.BodyPart.Body;
-if(_attacker!=null&&_attacker.isPlayerControlled()&&!isPlayerControlled())
-setDiscovered(true);
-getTile().addVisibilityForFaction(Const.Faction.Player);
-localp=m.Body.getSkills().buildPropertiesForBeingHit(_attacker,_skill,_hitInfo);
-_hitInfo.DamageRegular*=p.DamageReceivedRegularMult*p.DamageReceivedTotalMult;
-_hitInfo.DamageArmor*=p.DamageReceivedArmorMult*p.DamageReceivedTotalMult;
-localarmor=0;
-localarmorDamage=0;
-if(_hitInfo.DamageDirect<1.0)
-armor=p.Armor[_hitInfo.BodyPart]*p.ArmorMult[_hitInfo.BodyPart];
-armorDamage=Math.min(armor,_hitInfo.DamageArmor);
-armor=armor-armorDamage;
-_hitInfo.DamageInflictedArmor=Math.max(0,armorDamage);
-_hitInfo.DamageFatigue*=p.FatigueEffectMult;
-m.Body.m.Fatigue=Math.min(getFatigueMax(),Math.round(m.Body.m.Fatigue+_hitInfo.DamageFatigue*p.FatigueReceivedPerHitMult));
-localdamage=0;
-damage=damage+Math.maxf(0.0,_hitInfo.DamageRegular*_hitInfo.DamageDirect-armor*Const.Combat.ArmorDirectDamageMitigationMult);
-if(armor<=0||_hitInfo.DamageDirect>=1.0)
-damage=damage+Math.max(0,_hitInfo.DamageRegular*Math.maxf(0.0,1.0-_hitInfo.DamageDirect)-armorDamage);
-damage=damage*_hitInfo.BodyDamageMult;
-damage=Math.max(0,Math.max(damage,Math.min(_hitInfo.DamageMinimum,_hitInfo.DamageMinimum*p.DamageReceivedTotalMult)));
-_hitInfo.DamageInflictedHitpoints=damage;
-m.Body.getSkills().onDamageReceived(_attacker,_hitInfo.DamageInflictedHitpoints,_hitInfo.DamageInflictedArmor);
+_hitInfo.BodyDamageMult=1.0;
+_hitInfo.__MV_LindwurmTailAttacker<-_attacker;
+m.__MV_HitInfo=_hitInfo.weakref();
+m.__MV_IsDuringOnDamageReceived=true;
+localret=actor.onDamageReceived(_attacker,_skill,_hitInfo);
+m.__MV_IsDuringOnDamageReceived=false;
+if(isAlive())
 m.Racial.onDamageReceived(_attacker,_hitInfo.DamageInflictedHitpoints,_hitInfo.DamageInflictedArmor);
-if(armorDamage>0&&!isHiddenToPlayer())
-localarmorHitSound=m.Items.getAppearance().ImpactSound[_hitInfo.BodyPart];
-if(armorHitSound.len()>0)
-Sound.play(armorHitSound[Math.rand(0,armorHitSound.len()-1)],Const.Sound.Volume.ActorArmorHit,getPos());
-if(damage<Const.Combat.PlayPainSoundMinDamage)
-playSound(Const.Sound.ActorEvent.NoDamageReceived,Const.Sound.Volume.Actor*m.SoundVolume[Const.Sound.ActorEvent.NoDamageReceived]);
-if(damage>0)
-if(!m.IsAbleToDie&&damage>=m.Body.m.Hitpoints)
-m.Body.m.Hitpoints=1;
-else
-m.Body.m.Hitpoints=Math.round(m.Body.m.Hitpoints-damage);
-localfatalityType=Const.FatalityType.None;
-if(m.Body.m.Hitpoints<=0)
-m.IsDying=true;
-if(_skill!=null)
-if(_skill.getChanceDecapitate()>=100||_hitInfo.BodyPart==Const.BodyPart.Head&&Math.rand(1,100)<=_skill.getChanceDecapitate()*_hitInfo.FatalityChanceMult)
-fatalityType=Const.FatalityType.Decapitated;
-elseif(_skill.getChanceSmash()>=100||_hitInfo.BodyPart==Const.BodyPart.Head&&Math.rand(1,100)<=_skill.getChanceSmash()*_hitInfo.FatalityChanceMult)
-fatalityType=Const.FatalityType.Smashed;
-elseif(_skill.getChanceDisembowel()>=100||_hitInfo.BodyPart==Const.BodyPart.Body&&Math.rand(1,100)<=_skill.getChanceDisembowel()*_hitInfo.FatalityChanceMult)
-fatalityType=Const.FatalityType.Disemboweled;
-if(_hitInfo.DamageDirect<1.0)
-localoverflowDamage=_hitInfo.DamageArmor;
-if(m.Body.m.BaseProperties.Armor[_hitInfo.BodyPart]!=0)
-overflowDamage=overflowDamage-m.Body.m.BaseProperties.Armor[_hitInfo.BodyPart]*m.Body.m.BaseProperties.ArmorMult[_hitInfo.BodyPart];
-m.Body.m.BaseProperties.Armor[_hitInfo.BodyPart]=Math.max(0,m.Body.m.BaseProperties.Armor[_hitInfo.BodyPart]*m.Body.m.BaseProperties.ArmorMult[_hitInfo.BodyPart]-_hitInfo.DamageArmor);
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'snaturalarmorishitfor[b]"+Math.floor(_hitInfo.DamageArmor)+"[/b]damage");
-if(overflowDamage>0)
-m.Items.onDamageReceived(overflowDamage,fatalityType,_hitInfo.BodyPart==Const.BodyPart.Body?Const.ItemSlot.Body:Const.ItemSlot.Head,_attacker);
-if(getFaction()==Const.Faction.Player&&_attacker!=null&&_attacker.isAlive())
-Tactical.getCamera().quake(_attacker,this,5.0,0.16,0.3);
-if(damage<=0&&armorDamage>=0)
-if(!isHiddenToPlayer())
-locallayers=m.ShakeLayers[_hitInfo.BodyPart];
-localrecoverMult=1.0;
-if(_attacker!=null&&_attacker.isAlive())
-Tactical.getShaker().cancel(this);
-Tactical.getShaker().shake(this,_attacker.getTile(),m.IsShakingOnHit?2:3,Const.Combat.ShakeEffectArmorHitColor,Const.Combat.ShakeEffectArmorHitHighlight,Const.Combat.ShakeEffectArmorHitFactor,Const.Combat.ShakeEffectArmorSaturation,layers,recoverMult);
-m.Body.getSkills().update();
-setDirty(true);
-return0;
-if(damage>=Const.Combat.SpawnBloodMinDamage)
-spawnBloodDecals(getTile());
-if(m.Body.m.Hitpoints<=0)
-spawnBloodDecals(getTile());
-kill(_attacker,_skill,fatalityType);
-else
-if(damage>=Const.Combat.SpawnBloodEffectMinDamage)
-localmult=Math.maxf(0.75,Math.minf(2.0,damage/getHitpointsMax()*3.0));
-spawnBloodEffect(getTile(),mult);
-if(m.Body.m.CurrentProperties.IsAffectedByInjuries&&m.IsAbleToDie&&damage>=Const.Combat.InjuryMinDamage&&m.Body.m.CurrentProperties.ThresholdToReceiveInjuryMult!=0&&_hitInfo.InjuryThresholdMult!=0&&_hitInfo.Injuries!=null)
-localpotentialInjuries=[];
-localbonus=_hitInfo.BodyPart==Const.BodyPart.Head?1.25:1.0;
-foreach(injin_hitInfo.Injuries)
-if(inj.Threshold*_hitInfo.InjuryThresholdMult*Const.Combat.InjuryThresholdMult*m.Body.m.CurrentProperties.ThresholdToReceiveInjuryMult*bonus<=damage/(getHitpointsMax()*1.0))
-if(!m.Body.getSkills().hasSkill(inj.ID))
-potentialInjuries.push(inj.Script);
-if(potentialInjuries.len()!=0)
-localinjury=new("scripts/skills/"+potentialInjuries[Math.rand(0,potentialInjuries.len()-1)]);
-m.Body.getSkills().add(injury);
-if(isPlayerControlled()&&isKindOf(this,"player"))
-worsenMood(Const.MoodChange.Injury,"Sufferedaninjury");
-if(isPlayerControlled()||!isHiddenToPlayer())
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damageandsuffers"+injury.getNameOnly()+"!");
-elseif(damage>0&&!isHiddenToPlayer())
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damage");
-elseif(damage>0&&!isHiddenToPlayer())
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(this)+"\'s"+Const.Strings.BodyPartName[_hitInfo.BodyPart]+"ishitfor[b]"+Math.floor(damage)+"[/b]damage");
-if(m.Body.m.MoraleState!=Const.MoraleState.Ignore&&damage>=Const.Morale.OnHitMinDamage&&getCurrentProperties().IsAffectedByLosingHitpoints)
-checkMorale(-1,Const.Morale.OnHitBaseDifficulty*(1.0-getHitpoints()/getHitpointsMax()),Const.MoraleCheckType.Default,"",true);
-m.Body.getSkills().onAfterDamageReceived();
-if(damage>=Const.Combat.PlayPainSoundMinDamage&&m.Sound[Const.Sound.ActorEvent.DamageReceived].len()>0)
-localvolume=1.0;
-if(damage<Const.Combat.PlayPainVolumeMaxDamage)
-volume=damage/Const.Combat.PlayPainVolumeMaxDamage;
-playSound(Const.Sound.ActorEvent.DamageReceived,Const.Sound.Volume.Actor*m.SoundVolume[Const.Sound.ActorEvent.DamageReceived]*volume,m.SoundPitch);
-m.Body.getSkills().update();
-onUpdateInjuryLayer();
-if(!isHiddenToPlayer())
-locallayers=m.ShakeLayers[_hitInfo.BodyPart];
-localrecoverMult=Math.minf(1.5,Math.maxf(1.0,damage*2.0/getHitpointsMax()));
-if(_attacker!=null&&_attacker.isAlive())
-Tactical.getShaker().cancel(this);
-Tactical.getShaker().shake(this,_attacker.getTile(),m.IsShakingOnHit?2:3,Const.Combat.ShakeEffectHitpointsHitColor,Const.Combat.ShakeEffectHitpointsHitHighlight,Const.Combat.ShakeEffectHitpointsHitFactor,Const.Combat.ShakeEffectHitpointsSaturation,layers,recoverMult);
-setDirty(true);
-returndamage;
+returnret;
```

## entity/tactical/player :: setStartValuesEx

MV `mod_modular_vanilla/hooks/entity/tactical/player.nut:70`, vanilla `scripts/entity/tactical/player.nut:1945`; 39 vanilla lines, 21 differing lines

```diff
@@ -11,21 +11,4 @@
 if(_addTraits)
-localmaxTraits=Math.rand(Math.rand(0,1)==0?0:1,2);
-localtraits=[
-background
-];
-for(locali=0;i<maxTraits;i=++i)
-for(localj=0;j<10;j=++j)
-localtrait=Const.CharacterTraits[Math.rand(0,Const.CharacterTraits.len()-1)];
-localnextTrait=false;
-for(localk=0;k<traits.len();k=++k)
-if(traits[k].getID()==trait[0]||traits[k].isExcluded(trait[0]))
-nextTrait=true;
-break;
-if(!nextTrait)
-traits.push(new(trait[1]));
-break;
-for(locali=1;i<traits.len();i=++i)
-getSkills().add(traits[i]);
-if(traits[i].getContainer()!=null)
-traits[i].addTitle();
+foreach(tinMV_addTraits(MV_getMaxStartingTraits()))
+t.addTitle();
 background.addEquipment();
```

## entity/tactical/player :: setMoraleState

MV `mod_modular_vanilla/hooks/entity/tactical/player.nut:113`, vanilla `scripts/entity/tactical/player.nut:1213`; 11 vanilla lines, 10 differing lines

```diff
@@ -1,11 +1 @@
-if(_m==Const.MoraleState.Confident&&getSkills().hasSkill("trait.insecure"))
-return;
-if(_m==Const.MoraleState.Confident&&("State"inWorld)&&World.State!=null&&World.Assets.getOrigin().getID()=="scenario.anatomists")
-return;
-if(_m==Const.MoraleState.Fleeing&&getSkills().hasSkill("effects.ancient_priest_potion"))
-return;
-if(_m==Const.MoraleState.Fleeing&&getSkills().hasSkill("trait.oath_of_valor"))
-return;
-if(_m==Const.MoraleState.Confident&&getMoraleState()!=Const.MoraleState.Confident&&isPlacedOnMap()&&Time.getRound()>=1&&("State"inWorld)&&World.State!=null&&World.Ambitions.hasActiveAmbition()&&World.Ambitions.getActiveAmbition().getID()=="ambition.oath_of_camaraderie")
-World.Statistics.getFlags().increment("OathtakersBrosConfident");
 actor.setMoraleState(_m);
```

## entity/tactical/tactical_entity_manager :: update

MV `mod_modular_vanilla/hooks/entity/tactical/tactical_entity_manager.nut:5`, vanilla `scripts/entity/tactical/tactical_entity_manager.nut:499`; 14 vanilla lines, 12 differing lines

```diff
@@ -3,10 +3,10 @@
 return;
-if(Tactical.TurnSequenceBar.getActiveEntity()==null||Tactical.TurnSequenceBar.getActiveEntity().isPlayerControlled())
+if(!Tactical.State.isPaused()&&(Tactical.TurnSequenceBar.getActiveEntity()==null||Tactical.TurnSequenceBar.getActiveEntity().isPlayerControlled()))
 localinstances=[];
-for(locali=Const.Faction.Player+1;i!=m.Instances.len();i=++i)
-for(localj=0;j!=m.Instances[i].len();j=++j)
+for(locali=Const.Faction.Player+1;i!=m.Instances.len();i++)
+for(localj=0;j!=m.Instances[i].len();j++)
 instances.push(m.Instances[i][j]);
-if(instances.len()!=0&&m.LastIdleSound+Math.maxf(Const.Sound.IdleSoundMinDelay,Const.Sound.IdleSoundBaseDelay-Const.Sound.IdleSoundReducedDelay*instances.len())<Time.getVirtualTimeF())
-m.LastIdleSound=Time.getVirtualTimeF();
-instances[Math.rand(0,instances.len()-1)].playIdleSound();
+if(instances.len()!=0&&m.LastIdleSound+Math.maxf(Const.Sound.IdleSoundMinDelay,Const.Sound.IdleSoundBaseDelay-Const.Sound.IdleSoundReducedDelay*instances.len())<Time.getRealTimeF())
+m.LastIdleSound=Time.getRealTimeF();
+MSU.Array.rand(instances).playIdleSound();
 if(m.IsDirty)
```

## entity/world/player_party :: updateStrength

MV `mod_modular_vanilla/hooks/entity/world/player_party.nut:7`, vanilla `scripts/entity/world/player_party.nut:5`; 10 vanilla lines, 19 differing lines

```diff
@@ -1,10 +1,11 @@
 m.Strength=0.0;
-localroster=World.getPlayerRoster().getAll();
-if(roster.len()>World.Assets.getBrothersScaleMax())
-roster.sort(onLevelCompare);
-if(roster.len()<World.Assets.getBrothersScaleMin())
-m.Strength+=10.0*(World.Assets.getBrothersScaleMin()-roster.len());
-foreach(i,broinroster)
-if(i>=World.Assets.getBrothersScaleMax())
-break;
-m.Strength+=10.0+(bro.getLevel()-1)*2.0;
+localstrengths=World.getPlayerRoster().getAll().map(@(_bro)_bro.MV_getStrength());
+if(strengths.len()<World.Assets.getBrothersScaleMin())
+m.Strength+=MV_getEmptyBroStrength()*(World.Assets.getBrothersScaleMin()-strengths.len());
+if(strengths.len()>World.Assets.getBrothersScaleMax())
+strengths.sort(@(_a,_b)-_a<=>-_b);
+strengths=strengths.slice(0,World.Assets.getBrothersScaleMax());
+if(strengths.len()!=0)
+m.Strength+=strengths.reduce(@(_str1,_str2)_str1+_str2);
+if(!MSU.isNull(World.Assets.getOrigin()))
+m.Strength*=World.Assets.getOrigin().MV_getPlayerPartyStrengthMult();
```

## items/item :: clearSkills

MV `mod_modular_vanilla/hooks/items/item.nut:36`, vanilla `scripts/items/item.nut:505`; 5 vanilla lines, 5 differing lines

```diff
@@ -2,4 +2,5 @@
 return;
-foreach(i,skillinm.SkillPtrs)
-getContainer().getActor().getSkills().remove(skill);
+foreach(skillinm.SkillPtrs)
+skill.removeSelf();
 m.SkillPtrs=[];
+getContainer().getActor().getSkills().update();
```

## items/weapons/named/named_estoc :: onEquip

MV `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:5`, vanilla `scripts/items/weapons/named/named_estoc.nut:37`; 5 vanilla lines, 5 differing lines

```diff
@@ -1,4 +1,3 @@
-weapon.onEquip();
-localstab=new("scripts/skills/actives/estoc_stab_skill");
-addSkill(stab);
+named_weapon.onEquip();
+addSkill(new("scripts/skills/actives/estoc_stab_skill"));
 addSkill(new("scripts/skills/actives/perforate_skill"));
```

## items/weapons/named/named_poleaxe :: onEquip

MV `mod_modular_vanilla/hooks/items/weapons/named/named_poleaxe.nut:5`, vanilla `scripts/items/weapons/named/named_poleaxe.nut:42`; 13 vanilla lines, 2 differing lines

```diff
@@ -1,2 +1,2 @@
-weapon.onEquip();
+named_weapon.onEquip();
 localstrike=new("scripts/skills/actives/assault_skill");
```

## skills/actives/cascade_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/cascade_skill.nut:16`, vanilla `scripts/skills/actives/cascade_skill.nut:69`; 23 vanilla lines, 13 differing lines

```diff
@@ -3,3 +3,4 @@
 localret=attackEntity(_user,target);
-if((Tactical.TurnSequenceBar.getActiveEntity()==null||Tactical.TurnSequenceBar.getActiveEntity().getID()==_user.getID())&&(!_user.isHiddenToPlayer()||_targetTile.IsVisibleForPlayer))
+localactiveEntity=Tactical.TurnSequenceBar.getActiveEntity();
+if(activeEntity!=null&&activeEntity.getID()==_user.getID()&&(!_user.isHiddenToPlayer()||_targetTile.IsVisibleForPlayer))
 m.IsDoingAttackMove=false;
@@ -7,3 +8,3 @@
 Time.scheduleEvent(TimeUnit.Virtual,100,function(_skill)
-if(target.isAlive()&&_skill.getContainer()!=null)
+if(target.isAlive()&&_user.isAlive()&&!MSU.isNull(_skill.getContainer()))
 _skill.attackEntity(_user,target);
@@ -11,3 +12,5 @@
 Time.scheduleEvent(TimeUnit.Virtual,200,function(_skill)
-if(target.isAlive()&&_skill.getContainer()!=null)
+if(!_user.isAlive()||MSU.isNull(_skill.getContainer()))
+return;
+if(target.isAlive())
 _skill.attackEntity(_user,target);
@@ -18,5 +21,5 @@
 else
-if(target.isAlive())
+if(target.isAlive()&&_user.isAlive())
 ret=attackEntity(_user,target)||ret;
-if(target.isAlive())
+if(target.isAlive()&&_user.isAlive())
 ret=attackEntity(_user,target)||ret;
```

## skills/actives/corpse_explosion_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/corpse_explosion_skill.nut:5`, vanilla `scripts/skills/actives/corpse_explosion_skill.nut:123`; 13 vanilla lines, 4 differing lines

```diff
@@ -2,3 +2,3 @@
 if(isFleshCradle)
-Time.scheduleEvent(TimeUnit.Real,250,onDestroyFleshCradle.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,250,onDestroyFleshCradle.bindenv(this),{
 FleshCradle=_targetTile.getEntity()
@@ -7,3 +7,3 @@
 onRemoveCorpse(_targetTile);
-Time.scheduleEvent(TimeUnit.Real,250,onApply.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,250,onApply.bindenv(this),{
 Skill=this,
```

## skills/actives/fire_mortar_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/fire_mortar_skill.nut:5`, vanilla `scripts/skills/actives/fire_mortar_skill.nut:100`; 9 vanilla lines, 2 differing lines

```diff
@@ -5,3 +5,3 @@
 tile.spawnDetail(getImpactSprite(),Const.Tactical.DetailFlag.SpecialOverlay,false,true);
-Time.scheduleEvent(TimeUnit.Real,1000,onSpawnFireEffect.bindenv(this),this);
+Time.scheduleEvent(TimeUnit.Virtual,1000,onSpawnFireEffect.bindenv(this),this);
 if(!_user.isHiddenToPlayer())
```

## skills/actives/fire_mortar_skill :: updateImpact

MV `mod_modular_vanilla/hooks/skills/actives/fire_mortar_skill.nut:30`, vanilla `scripts/skills/actives/fire_mortar_skill.nut:85`; 4 vanilla lines, 4 differing lines

```diff
@@ -2,3 +2,3 @@
 getContainer().getActor().setActionPoints(0);
-Sound.play(m.SoundOnHit[Math.rand(0,m.SoundOnHit.len()-1)],1.0,m.AffectedTiles[0].Pos);
-Time.scheduleEvent(TimeUnit.Real,1400,onImpact.bindenv(this),this);
+Sound.play(MSU.Array.rand(m.SoundOnHit),1.0,m.AffectedTiles[0].Pos);
+Time.scheduleEvent(TimeUnit.Virtual,1400,onImpact.bindenv(this),this);
```

## skills/actives/geomancy_once_skill :: updateTiles

MV `mod_modular_vanilla/hooks/skills/actives/geomancy_once_skill.nut:5`, vanilla `scripts/skills/actives/geomancy_once_skill.nut:50`; 3 vanilla lines, 4 differing lines

```diff
@@ -1,3 +1,3 @@
 if(m.AffectedTiles.len()!=0)
-Sound.play(m.SoundOnHit[Math.rand(0,m.SoundOnHit.len()-1)],1.0,m.AffectedTiles[0].Pos);
-Time.scheduleEvent(TimeUnit.Real,100,onLowerTiles.bindenv(this),this);
+Sound.play(MSU.Array.rand(m.SoundOnHit),1.0,m.AffectedTiles[0].Pos);
+Time.scheduleEvent(TimeUnit.Virtual,100,onLowerTiles.bindenv(this),this);
```

## skills/actives/hail_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/hail_skill.nut:21`, vanilla `scripts/skills/actives/hail_skill.nut:82`; 23 vanilla lines, 13 differing lines

```diff
@@ -3,3 +3,4 @@
 localret=attackEntity(_user,target);
-if((Tactical.TurnSequenceBar.getActiveEntity()==null||Tactical.TurnSequenceBar.getActiveEntity().getID()==_user.getID())&&(!_user.isHiddenToPlayer()||_targetTile.IsVisibleForPlayer))
+localactiveEntity=Tactical.TurnSequenceBar.getActiveEntity();
+if(activeEntity!=null&&activeEntity.getID()==_user.getID()&&(!_user.isHiddenToPlayer()||_targetTile.IsVisibleForPlayer))
 m.IsDoingAttackMove=false;
@@ -7,3 +8,3 @@
 Time.scheduleEvent(TimeUnit.Virtual,100,function(_skill)
-if(target.isAlive()&&_skill.getContainer()!=null)
+if(target.isAlive()&&_user.isAlive()&&!MSU.isNull(_skill.getContainer()))
 _skill.attackEntity(_user,target);
@@ -11,3 +12,5 @@
 Time.scheduleEvent(TimeUnit.Virtual,200,function(_skill)
-if(target.isAlive()&&_skill.getContainer()!=null)
+if(!_user.isAlive()||MSU.isNull(_skill.getContainer()))
+return;
+if(target.isAlive())
 _skill.attackEntity(_user,target);
@@ -18,5 +21,5 @@
 else
-if(target.isAlive())
+if(target.isAlive()&&_user.isAlive())
 ret=attackEntity(_user,target)||ret;
-if(target.isAlive())
+if(target.isAlive()&&_user.isAlive())
 ret=attackEntity(_user,target)||ret;
```

## skills/actives/lightning_storm_skill :: updateImpact

MV `mod_modular_vanilla/hooks/skills/actives/lightning_storm_skill.nut:5`, vanilla `scripts/skills/actives/lightning_storm_skill.nut:102`; 3 vanilla lines, 4 differing lines

```diff
@@ -1,3 +1,3 @@
 if(m.AffectedTiles.len()!=0)
-Sound.play(m.SoundOnHit[Math.rand(0,m.SoundOnHit.len()-1)],0.8);
-Time.scheduleEvent(TimeUnit.Real,600,onImpact.bindenv(this),this);
+Sound.play(MSU.Array.rand(m.SoundOnHit),0.8);
+Time.scheduleEvent(TimeUnit.Virtual,600,onImpact.bindenv(this),this);
```

## skills/actives/lightning_storm_skill :: onImpact

MV `mod_modular_vanilla/hooks/skills/actives/lightning_storm_skill.nut:19`, vanilla `scripts/skills/actives/lightning_storm_skill.nut:149`; 32 vanilla lines, 2 differing lines

```diff
@@ -4,3 +4,3 @@
 foreach(i,tin_tag.m.AffectedTiles)
-Time.scheduleEvent(TimeUnit.Real,i*30,function(_data)
+Time.scheduleEvent(TimeUnit.Virtual,i*30,function(_data)
 localtile=_data.Tile;
```

## skills/actives/throw_acid_flask :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/throw_acid_flask.nut:14`, vanilla `scripts/skills/actives/throw_acid_flask.nut:111`; 11 vanilla lines, 8 differing lines

```diff
@@ -1,8 +1,9 @@
 localtargetEntity=_targetTile.getEntity();
+localdelay=1;
 if(m.IsShowingProjectile&&m.ProjectileType!=0)
+if(_user.getTile().getDistanceTo(targetEntity.getTile())>=Const.Combat.SpawnProjectileMinDist)
 localflip=!m.IsProjectileRotated&&targetEntity.getPos().X>_user.getPos().X;
-if(_user.getTile().getDistanceTo(targetEntity.getTile())>=Const.Combat.SpawnProjectileMinDist)
-Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),targetEntity.getTile(),1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
+delay=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),targetEntity.getTile(),1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
 _user.getItems().unequip(_user.getItems().getItemAtSlot(Const.ItemSlot.Offhand));
-Time.scheduleEvent(TimeUnit.Real,200,onApplyAcid.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,delay,onApplyAcid.bindenv(this),{
 Skill=this,
@@ -10,2 +11 @@
 });
-returntrue;
```

## skills/actives/throw_daze_bomb_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/throw_daze_bomb_skill.nut:14`, vanilla `scripts/skills/actives/throw_daze_bomb_skill.nut:103`; 10 vanilla lines, 8 differing lines

```diff
@@ -1,7 +1,8 @@
+localdelay=1;
 if(m.IsShowingProjectile&&m.ProjectileType!=0)
+if(_user.getTile().getDistanceTo(_targetTile)>=Const.Combat.SpawnProjectileMinDist)
 localflip=!m.IsProjectileRotated&&_targetTile.Pos.X>_user.getPos().X;
-if(_user.getTile().getDistanceTo(_targetTile)>=Const.Combat.SpawnProjectileMinDist)
-Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
+delay=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
 _user.getItems().unequip(_user.getItems().getItemAtSlot(Const.ItemSlot.Offhand));
-Time.scheduleEvent(TimeUnit.Real,250,onApply.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,delay,onApply.bindenv(this),{
 Skill=this,
@@ -9,2 +10 @@
 });
-returntrue;
```

## skills/actives/throw_fire_bomb_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/throw_fire_bomb_skill.nut:14`, vanilla `scripts/skills/actives/throw_fire_bomb_skill.nut:109`; 11 vanilla lines, 8 differing lines

```diff
@@ -1,7 +1,8 @@
+localdelay=1;
 if(m.IsShowingProjectile&&m.ProjectileType!=0)
+if(_user.getTile().getDistanceTo(_targetTile)>=Const.Combat.SpawnProjectileMinDist)
 localflip=!m.IsProjectileRotated&&_targetTile.Pos.X>_user.getPos().X;
-if(_user.getTile().getDistanceTo(_targetTile)>=Const.Combat.SpawnProjectileMinDist)
-Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
+delay=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
 _user.getItems().unequip(_user.getItems().getItemAtSlot(Const.ItemSlot.Offhand));
-Time.scheduleEvent(TimeUnit.Real,250,onApply.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,delay,onApply.bindenv(this),{
 Skill=this,
@@ -10,2 +11 @@
 });
-returntrue;
```

## skills/actives/throw_holy_water :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/throw_holy_water.nut:14`, vanilla `scripts/skills/actives/throw_holy_water.nut:110`; 11 vanilla lines, 8 differing lines

```diff
@@ -1,8 +1,9 @@
 localtargetEntity=_targetTile.getEntity();
+localdelay=1;
 if(m.IsShowingProjectile&&m.ProjectileType!=0)
+if(_user.getTile().getDistanceTo(targetEntity.getTile())>=Const.Combat.SpawnProjectileMinDist)
 localflip=!m.IsProjectileRotated&&targetEntity.getPos().X>_user.getPos().X;
-if(_user.getTile().getDistanceTo(targetEntity.getTile())>=Const.Combat.SpawnProjectileMinDist)
-Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),targetEntity.getTile(),1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
+delay=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),targetEntity.getTile(),1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
 _user.getItems().unequip(_user.getItems().getItemAtSlot(Const.ItemSlot.Offhand));
-Time.scheduleEvent(TimeUnit.Real,200,onApplyEffect.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,delay,onApplyEffect.bindenv(this),{
 Skill=this,
@@ -10,2 +11 @@
 });
-returntrue;
```

## skills/actives/throw_smoke_bomb_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/throw_smoke_bomb_skill.nut:14`, vanilla `scripts/skills/actives/throw_smoke_bomb_skill.nut:114`; 11 vanilla lines, 8 differing lines

```diff
@@ -1,7 +1,8 @@
+localdelay=1;
 if(m.IsShowingProjectile&&m.ProjectileType!=0)
+if(_user.getTile().getDistanceTo(_targetTile)>=Const.Combat.SpawnProjectileMinDist)
 localflip=!m.IsProjectileRotated&&_targetTile.Pos.X>_user.getPos().X;
-if(_user.getTile().getDistanceTo(_targetTile)>=Const.Combat.SpawnProjectileMinDist)
-Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
+delay=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
 _user.getItems().unequip(_user.getItems().getItemAtSlot(Const.ItemSlot.Offhand));
-Time.scheduleEvent(TimeUnit.Real,250,onApply.bindenv(this),{
+Time.scheduleEvent(TimeUnit.Virtual,delay,onApply.bindenv(this),{
 Skill=this,
@@ -10,2 +11 @@
 });
-returntrue;
```

## skills/actives/voice_of_davkul_skill :: onUse

MV `mod_modular_vanilla/hooks/skills/actives/voice_of_davkul_skill.nut:4`, vanilla `scripts/skills/actives/voice_of_davkul_skill.nut:46`; 9 vanilla lines, 9 differing lines

```diff
@@ -1,8 +1,5 @@
-localactors=Tactical.Entities.getAllInstancesAsArray();
-foreach(ainactors)
-if(a.getID()==_user.getID())
+foreach(ainTactical.Entities.getAllInstancesAsArray())
+if(a.getID()==_user.getID()||a.getFatigue()==0)
 continue;
-if(a.getFatigue()==0)
-continue;
-if(a.getType()==Const.EntityType.Cultist||a.isPlayerControlled()&&a.getBackground()!=null&&(a.getBackground().getID()=="background.cultist"||a.getBackground().getID()=="background.converted_cultist"))
+if(a.getType()==Const.EntityType.Cultist||a.isPlayerControlled()&&!MSU.isNull(a.getBackground())&&(a.getBackground().getID()=="background.cultist"||a.getBackground().getID()=="background.converted_cultist"))
 a.getSkills().add(new("scripts/skills/effects/voice_of_davkul_effect"));
```

## skills/injury/dislocated_shoulder_injury :: onUpdate

MV `mod_modular_vanilla/hooks/skills/injury/dislocated_shoulder_injury.nut:6`, vanilla `scripts/skills/injury/dislocated_shoulder_injury.nut:41`; 5 vanilla lines, 1 differing lines

```diff
@@ -4,2 +4 @@
 _properties.ActionPoints-=3;
-getContainer().getActor().setActionPoints(Math.min(_properties.ActionPoints,getContainer().getActor().getActionPoints()));
```

## skills/skill :: getFatigueCost

MV `mod_modular_vanilla/hooks/skills/skill.nut:24`, vanilla `scripts/skills/skill.nut:372`; 13 vanilla lines, 3 differing lines

```diff
@@ -10,3 +10,4 @@
 fatigueMultAdjust=fatigueMultAdjust*skill.FatigueMultAdjust;
-returnMath.max(0,Math.round(Math.ceil(m.FatigueCost*m.FatigueCostMult*containerProperties.FatigueEffectMult*fatigueMultAdjust)+fatigueAdjust));
+localfatigueCost=m.FatigueCost*m.FatigueCostMult*containerProperties.FatigueEffectMult*fatigueMultAdjust+fatigueAdjust;
+returnMath.max(0,Math.round(Math.ceil(MSU.Math.roundToDec(fatigueCost,1))));
 else
```

## skills/skill :: getHitchance

MV `mod_modular_vanilla/hooks/skills/skill.nut:264`, vanilla `scripts/skills/skill.nut:1262`; 28 vanilla lines, 29 differing lines

```diff
@@ -1,28 +1 @@
-if(!_targetEntity.isAttackable())
-return0;
-localuser=m.Container.getActor();
-localproperties=m.Container.buildPropertiesForUse(this,_targetEntity);
-if(!isUsingHitchance())
-return100;
-localallowDiversion=m.IsRanged&&m.MaxRangeBonus>1;
-localdefenderProperties=_targetEntity.getSkills().buildPropertiesForDefense(user,this);
-localskill=m.IsRanged?properties.RangedSkill*properties.RangedSkillMult:properties.MeleeSkill*properties.MeleeSkillMult;
-localdefense=_targetEntity.getDefense(user,this,defenderProperties);
-locallevelDifference=_targetEntity.getTile().Level-user.getTile().Level;
-localdistanceToTarget=user.getTile().getDistanceTo(_targetEntity.getTile());
-localtoHit=skill-defense;
-if(m.IsRanged)
-toHit=toHit+(distanceToTarget-m.MinRange)*properties.HitChanceAdditionalWithEachTile*properties.HitChanceWithEachTileMult;
-if(levelDifference<0)
-toHit=toHit+Const.Combat.LevelDifferenceToHitBonus;
-else
-toHit=toHit+Const.Combat.LevelDifferenceToHitMalus*levelDifference;
-toHit=toHit*properties.TotalAttackToHitMult;
-toHit=toHit+Math.max(0,100-toHit)*(1.0-defenderProperties.TotalDefenseToHitMult);
-localuserTile=user.getTile();
-if(allowDiversion&&m.IsRanged&&userTile.getDistanceTo(_targetEntity.getTile())>1)
-localblockedTiles=Const.Tactical.Common.getBlockedTiles(userTile,_targetEntity.getTile(),user.getFaction(),true);
-if(blockedTiles.len()!=0)
-localblockChance=Const.Combat.RangedAttackBlockedChance*properties.RangedAttackBlockedChanceMult;
-toHit=Math.floor(toHit*(1.0-blockChance));
-returnMath.max(5,Math.min(95,toHit));
+returnMV_getHitchance(_targetEntity);
```

## skills/skill :: attackEntity

MV `mod_modular_vanilla/hooks/skills/skill.nut:462`, vanilla `scripts/skills/skill.nut:1317`; 158 vanilla lines, 168 differing lines

```diff
@@ -2,11 +2,20 @@
 returnfalse;
+localattackInfo=cloneConst.Tactical.MV_AttackInfo;
+Tactical.State.m.__MV_CurrentAttackInfos.push(attackInfo.weakref());
+attackInfo.User=_user;
+attackInfo.Target=_targetEntity;
+attackInfo.AllowDiversion=_allowDiversion;
 localproperties=m.Container.buildPropertiesForUse(this,_targetEntity);
+attackInfo.PropertiesForUse=properties;
 localuserTile=_user.getTile();
 localastray=false;
-if(_allowDiversion&&m.IsRanged&&userTile.getDistanceTo(_targetEntity.getTile())>1)
-localblockedTiles=Const.Tactical.Common.getBlockedTiles(userTile,_targetEntity.getTile(),_user.getFaction());
-if(blockedTiles.len()!=0&&Math.rand(1,100)<=Math.ceil(Const.Combat.RangedAttackBlockedChance*properties.RangedAttackBlockedChanceMult*100))
+if(_allowDiversion&&isRanged()&&userTile.getDistanceTo(_targetEntity.getTile())>1)
+localastrayTarget=MV_getDiversionTarget(_user,_targetEntity,properties);
+if(astrayTarget!=null)
 _allowDiversion=false;
 astray=true;
-_targetEntity=blockedTiles[Math.rand(0,blockedTiles.len()-1)].getEntity();
+_targetEntity=astrayTarget;
+attackInfo.AllowDiversion=false;
+attackInfo.IsAstray=true;
+attackInfo.Target=_targetEntity;
 if(!_targetEntity.isAttackable())
@@ -18,2 +27,3 @@
 localdefenderProperties=_targetEntity.getSkills().buildPropertiesForDefense(_user,this);
+attackInfo.PropertiesForDefense=defenderProperties;
 localdefense=_targetEntity.getDefense(_user,this,defenderProperties);
@@ -21,138 +31,28 @@
 localdistanceToTarget=_user.getTile().getDistanceTo(_targetEntity.getTile());
-localtoHit=0;
-localskill=m.IsRanged?properties.RangedSkill*properties.RangedSkillMult:properties.MeleeSkill*properties.MeleeSkillMult;
-toHit=toHit+skill;
-toHit=toHit-defense;
-if(m.IsRanged)
-toHit=toHit+(distanceToTarget-m.MinRange)*properties.HitChanceAdditionalWithEachTile*properties.HitChanceWithEachTileMult;
-if(levelDifference<0)
-toHit=toHit+Const.Combat.LevelDifferenceToHitBonus;
-else
-toHit=toHit+Const.Combat.LevelDifferenceToHitMalus*levelDifference;
-localshieldBonus=0;
-localshield=_targetEntity.getItems().getItemAtSlot(Const.ItemSlot.Offhand);
-if(shield!=null&&shield.isItemType(Const.Items.ItemType.Shield))
-shieldBonus=(m.IsRanged?shield.getRangedDefense():shield.getMeleeDefense())*(_targetEntity.getCurrentProperties().IsSpecializedInShields?1.25:1.0);
-if(_targetEntity.getSkills().hasSkill("effects.shieldwall"))
-shieldBonus=shieldBonus*2;
-toHit=toHit*properties.TotalAttackToHitMult;
-toHit=toHit+Math.max(0,100-toHit)*(1.0-defenderProperties.TotalDefenseToHitMult);
-if(m.IsRanged&&!_allowDiversion&&m.IsShowingProjectile)
-toHit=toHit+properties.HitChanceOnDiversion;
-properties.DamageTotalMult*=properties.DamageTotalOnDiversionMult;
-if(defense>-100&&skill>-100)
-toHit=Math.max(5,Math.min(95,toHit));
-_targetEntity.onAttacked(_user);
-if(m.IsDoingAttackMove&&!_user.isHiddenToPlayer()&&!_targetEntity.isHiddenToPlayer())
-Tactical.getShaker().cancel(_user);
-if(m.IsDoingForwardMove)
-Tactical.getShaker().shake(_user,_targetEntity.getTile(),5);
-else
-localotherDir=_targetEntity.getTile().getDirectionTo(_user.getTile());
-if(_user.getTile().hasNextTile(otherDir))
-Tactical.getShaker().shake(_user,_user.getTile().getNextTile(otherDir),6);
-if(!_targetEntity.isAbleToDie()&&_targetEntity.getHitpoints()==1)
-toHit=0;
+localtoHit;
 if(!isUsingHitchance())
 toHit=100;
-localr=Math.rand(1,100);
-if(("Assets"inWorld)&&World.Assets!=null&&World.Assets.getCombatDifficulty()==0)
-if(_user.isPlayerControlled())
-r=Math.max(1,r-5);
-elseif(_targetEntity.isPlayerControlled())
-r=Math.min(100,r+5);
-localisHit=r<=toHit;
+elseif(!_targetEntity.isAbleToDie()&&_targetEntity.getHitpoints()==1)
+toHit=0;
+else
+toHit=MV_getHitchance(_targetEntity,false,properties,defenderProperties);
+if(m.IsRanged&&!_allowDiversion&&m.IsShowingProjectile)
+toHit=Math.max(Const.Combat.MV_HitChanceMin,Math.min(Const.Combat.MV_HitChanceMax,toHit+Const.Combat.MV_DiversionHitChanceAdd));
+properties.DamageTotalMult*=Const.Combat.MV_DiversionDamageMult;
+attackInfo.ChanceToHit=toHit;
+attackInfo.Roll=Math.rand(1,100);
+MV_onAttackRolled(attackInfo);
+MV_doAttackShake(attackInfo);
+_targetEntity.onAttacked(_user);
 if(!_user.isHiddenToPlayer()&&!_targetEntity.isHiddenToPlayer())
-localrolled=r;
-Tactical.EventLog.log_newline();
-if(astray)
-if(isUsingHitchance())
+MV_printAttackToLog(attackInfo);
+localisHit=attackInfo.Roll<=attackInfo.ChanceToHit;
+if(isHit&&Math.rand(1,100)<=defenderProperties.RerollDefenseChance)
+attackInfo.Roll=Math.rand(1,100);
+isHit=attackInfo.Roll<=attackInfo.ChanceToHit;
 if(isHit)
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(_user)+"uses"+getName()+"andtheshotgoesastrayandhits"+Const.UI.getColorizedEntityName(_targetEntity)+"(Chance:"+Math.min(95,Math.max(5,toHit))+",Rolled:"+rolled+")");
-else
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(_user)+"uses"+getName()+"andtheshotgoesastrayandmisses"+Const.UI.getColorizedEntityName(_targetEntity)+"(Chance:"+Math.min(95,Math.max(5,toHit))+",Rolled:"+rolled+")");
-else
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(_user)+"uses"+getName()+"andtheshotgoesastrayandhits"+Const.UI.getColorizedEntityName(_targetEntity));
-elseif(isUsingHitchance())
-if(isHit)
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(_user)+"uses"+getName()+"andhits"+Const.UI.getColorizedEntityName(_targetEntity)+"(Chance:"+Math.min(95,Math.max(5,toHit))+",Rolled:"+rolled+")");
-else
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(_user)+"uses"+getName()+"andmisses"+Const.UI.getColorizedEntityName(_targetEntity)+"(Chance:"+Math.min(95,Math.max(5,toHit))+",Rolled:"+rolled+")");
-else
-Tactical.EventLog.logEx(Const.UI.getColorizedEntityName(_user)+"uses"+getName()+"andhits"+Const.UI.getColorizedEntityName(_targetEntity));
-if(isHit&&Math.rand(1,100)<=_targetEntity.getCurrentProperties().RerollDefenseChance)
-r=Math.rand(1,100);
-isHit=r<=toHit;
-if(isHit)
-getContainer().setBusy(true);
-localinfo={
-Skill=this,
-Container=getContainer(),
-User=_user,
-TargetEntity=_targetEntity,
-Properties=properties,
-DistanceToTarget=distanceToTarget
-};
-if(m.IsShowingProjectile&&m.ProjectileType!=0&&_user.getTile().getDistanceTo(_targetEntity.getTile())>=Const.Combat.SpawnProjectileMinDist&&(!_user.isHiddenToPlayer()||!_targetEntity.isHiddenToPlayer()))
-localflip=!m.IsProjectileRotated&&_targetEntity.getPos().X>_user.getPos().X;
-localtime=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),_targetEntity.getTile(),1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
-Time.scheduleEvent(TimeUnit.Virtual,time,onScheduledTargetHit,info);
-if(m.SoundOnHit.len()!=0)
-Time.scheduleEvent(TimeUnit.Virtual,time+m.SoundOnHitDelay,onPlayHitSound.bindenv(this),{
-Sound=m.SoundOnHit[Math.rand(0,m.SoundOnHit.len()-1)],
-Pos=_targetEntity.getPos()
-});
-else
-if(m.SoundOnHit.len()!=0)
-Sound.play(m.SoundOnHit[Math.rand(0,m.SoundOnHit.len()-1)],Const.Sound.Volume.Skill*m.SoundVolume,_targetEntity.getPos());
-if(Tactical.State.getStrategicProperties()!=null&&Tactical.State.getStrategicProperties().IsArenaMode&&toHit<=15)
-Sound.play(Const.Sound.ArenaShock[Math.rand(0,Const.Sound.ArenaShock.len()-1)],Const.Sound.Volume.Tactical*Const.Sound.Volume.Arena);
-onScheduledTargetHit(info);
+MV_onAttackEntityHit(attackInfo);
 returntrue;
 else
-localdistanceToTarget=_user.getTile().getDistanceTo(_targetEntity.getTile());
-_targetEntity.onMissed(_user,this,m.IsShieldRelevant&&shield!=null&&r<=toHit+shieldBonus*2);
-m.Container.onTargetMissed(this,_targetEntity);
-localprohibitDiversion=false;
-if(_allowDiversion&&m.IsRanged&&!_user.isPlayerControlled()&&Math.rand(1,100)<=25&&distanceToTarget>2)
-localtargetTile=_targetEntity.getTile();
-for(locali=0;i<Const.Direction.COUNT;i=++i)
-if(!targetTile.hasNextTile(i))
-else
-localtile=targetTile.getNextTile(i);
-if(tile.IsEmpty)
-elseif(tile.IsOccupiedByActor&&tile.getEntity().isAlliedWith(_user))
-prohibitDiversion=true;
-break;
-if(_allowDiversion&&m.IsRanged&&!(m.IsShieldRelevant&&shield!=null&&r<=toHit+shieldBonus*2)&&!prohibitDiversion&&distanceToTarget>2)
-divertAttack(_user,_targetEntity);
-elseif(m.IsShieldRelevant&&shield!=null&&r<=toHit+shieldBonus*2)
-localinfo={
-Skill=this,
-User=_user,
-TargetEntity=_targetEntity,
-Shield=shield
-};
-if(m.IsShowingProjectile&&m.ProjectileType!=0)
-localdivertTile=_targetEntity.getTile();
-localflip=!m.IsProjectileRotated&&_targetEntity.getPos().X>_user.getPos().X;
-localtime=0;
-if(_user.getTile().getDistanceTo(divertTile)>=Const.Combat.SpawnProjectileMinDist)
-time=Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),divertTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
-Time.scheduleEvent(TimeUnit.Virtual,time,onShieldHit,info);
-else
-onShieldHit(info);
-else
-if(m.SoundOnMiss.len()!=0)
-Sound.play(m.SoundOnMiss[Math.rand(0,m.SoundOnMiss.len()-1)],Const.Sound.Volume.Skill*m.SoundVolume,_targetEntity.getPos());
-if(m.IsShowingProjectile&&m.ProjectileType!=0)
-localdivertTile=_targetEntity.getTile();
-localflip=!m.IsProjectileRotated&&_targetEntity.getPos().X>_user.getPos().X;
-if(_user.getTile().getDistanceTo(divertTile)>=Const.Combat.SpawnProjectileMinDist)
-Tactical.spawnProjectileEffect(Const.ProjectileSprite[m.ProjectileType],_user.getTile(),divertTile,1.0,m.ProjectileTimeScale,m.IsProjectileRotated,flip);
-if(Tactical.State.getStrategicProperties()!=null&&Tactical.State.getStrategicProperties().IsArenaMode)
-if(toHit>=90||_targetEntity.getHitpointsPct()<=0.1)
-Sound.play(Const.Sound.ArenaMiss[Math.rand(0,Const.Sound.ArenaBigMiss.len()-1)],Const.Sound.Volume.Tactical*Const.Sound.Volume.Arena);
-elseif(Math.rand(1,100)<=20)
-Sound.play(Const.Sound.ArenaMiss[Math.rand(0,Const.Sound.ArenaMiss.len()-1)],Const.Sound.Volume.Tactical*Const.Sound.Volume.Arena);
+MV_onAttackEntityMissed(attackInfo);
 returnfalse;
```

## skills/skill :: onScheduledTargetHit

MV `mod_modular_vanilla/hooks/skills/skill.nut:581`, vanilla `scripts/skills/skill.nut:1747`; 54 vanilla lines, 15 differing lines

```diff
@@ -11,9 +11,2 @@
 bodyPartDamageMult=bodyPartDamageMult*_info.Properties.DamageAgainstMult[bodyPart];
-localdamageMult=m.IsRanged?_info.Properties.RangedDamageMult:_info.Properties.MeleeDamageMult;
-damageMult=damageMult*_info.Properties.DamageTotalMult;
-localdamageRegular=Math.rand(_info.Properties.DamageRegularMin,_info.Properties.DamageRegularMax)*_info.Properties.DamageRegularMult;
-localdamageArmor=Math.rand(_info.Properties.DamageRegularMin,_info.Properties.DamageRegularMax)*_info.Properties.DamageArmorMult;
-damageRegular=Math.max(0,damageRegular+_info.DistanceToTarget*_info.Properties.DamageAdditionalWithEachTile);
-damageArmor=Math.max(0,damageArmor+_info.DistanceToTarget*_info.Properties.DamageAdditionalWithEachTile);
-localdamageDirect=Math.minf(1.0,_info.Properties.DamageDirectMult*(m.DirectDamageMult+_info.Properties.DamageDirectAdd+(m.IsRanged?_info.Properties.DamageDirectRangedAdd:_info.Properties.DamageDirectMeleeAdd)));
 localinjuries;
@@ -24,5 +17,7 @@
 localhitInfo=cloneConst.Tactical.HitInfo;
-hitInfo.DamageRegular=damageRegular*damageMult;
-hitInfo.DamageArmor=damageArmor*damageMult;
-hitInfo.DamageDirect=damageDirect;
+hitInfo.MV_PropertiesForUse=_info.Properties;
+hitInfo.MV_PropertiesForDefense=_info.DefenderProperties;
+hitInfo.DamageRegular=MV_getDamageRegular(_info.Properties,_info.TargetEntity);
+hitInfo.DamageArmor=MV_getDamageArmor(_info.Properties,_info.TargetEntity);
+hitInfo.DamageDirect=MV_getDamageDirect(_info.Properties,_info.TargetEntity);
 hitInfo.DamageFatigue=Const.Combat.FatigueReceivedPerHit*_info.Properties.FatigueDealtPerHitMult;
```
