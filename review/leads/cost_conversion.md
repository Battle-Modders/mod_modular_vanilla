# Cost conversions in actives

Every `onAfterUpdate` of a vanilla active that MV replaces, next to vanilla (whole bodies). `Differs` compares only the names used (properties, constants, fields that are written): a lead, not a finding. Values need a look at both bodies.

## aimed_shot

MV `mod_modular_vanilla/hooks/skills/actives/aimed_shot.nut:3`, vanilla `scripts/skills/actives/aimed_shot.nut:158`

```squirrel
// vanilla
{
  this.m.MaxRange = this.m.Item.getRangeMax() + (_properties.IsSpecializedInBows ? 1 : 0);
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  this.m.FatigueCostMult = _properties.IsSpecializedInBows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInBows)
  {
    this.m.MaxRange += 1;
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## assault_skill

MV `mod_modular_vanilla/hooks/skills/actives/assault_skill.nut:3`, vanilla `scripts/skills/actives/assault_skill.nut:99`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
}
// MV
{
  if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## bash

MV `mod_modular_vanilla/hooks/skills/actives/bash.nut:3`, vanilla `scripts/skills/actives/bash.nut:54`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInMaces ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInMaces)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## batter_skill

MV `mod_modular_vanilla/hooks/skills/actives/batter_skill.nut:3`, vanilla `scripts/skills/actives/batter_skill.nut:82`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInHammers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInHammers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## cascade_skill

MV `mod_modular_vanilla/hooks/skills/actives/cascade_skill.nut:3`, vanilla `scripts/skills/actives/cascade_skill.nut:64`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## censer_castigate_skill

MV `mod_modular_vanilla/hooks/skills/actives/censer_castigate_skill.nut:3`, vanilla `scripts/skills/actives/censer_castigate_skill.nut:88`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## censer_strike

MV `mod_modular_vanilla/hooks/skills/actives/censer_strike.nut:3`, vanilla `scripts/skills/actives/censer_strike.nut:83`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## chop

MV `mod_modular_vanilla/hooks/skills/actives/chop.nut:3`, vanilla `scripts/skills/actives/chop.nut:57`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInAxes ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInAxes)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## cleave

MV `mod_modular_vanilla/hooks/skills/actives/cleave.nut:3`, vanilla `scripts/skills/actives/cleave.nut:74`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCleavers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInCleavers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## crumble_skill

MV `mod_modular_vanilla/hooks/skills/actives/crumble_skill.nut:3`, vanilla `scripts/skills/actives/crumble_skill.nut:76`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInMaces ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInMaces)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## crush_armor

MV `mod_modular_vanilla/hooks/skills/actives/crush_armor.nut:3`, vanilla `scripts/skills/actives/crush_armor.nut:74`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInHammers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInHammers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## cudgel_skill

MV `mod_modular_vanilla/hooks/skills/actives/cudgel_skill.nut:3`, vanilla `scripts/skills/actives/cudgel_skill.nut:62`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInMaces ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInMaces)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## deathblow_skill

MV `mod_modular_vanilla/hooks/skills/actives/deathblow_skill.nut:3`, vanilla `scripts/skills/actives/deathblow_skill.nut:54`

```squirrel
// vanilla
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult = this.Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = 3;
  }
}
// MV
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.m.ActionPointCost > 1)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## decapitate

MV `mod_modular_vanilla/hooks/skills/actives/decapitate.nut:3`, vanilla `scripts/skills/actives/decapitate.nut:99`

```squirrel
// vanilla
{
  if (this.m.ApplySwordMastery)
  {
    this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  }
  else
  {
    this.m.FatigueCostMult = _properties.IsSpecializedInCleavers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  }
}
// MV
{
  if (this.m.ApplySwordMastery)
  {
    if (_properties.IsSpecializedInSwords)
    {
      this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    }
  }
  else if (_properties.IsSpecializedInCleavers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## demolish_armor_skill

MV `mod_modular_vanilla/hooks/skills/actives/demolish_armor_skill.nut:3`, vanilla `scripts/skills/actives/demolish_armor_skill.nut:94`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInHammers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInHammers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## disarm_skill

MV `mod_modular_vanilla/hooks/skills/actives/disarm_skill.nut:3`, vanilla `scripts/skills/actives/disarm_skill.nut:77`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCleavers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInCleavers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## estoc_stab_skill

MV `mod_modular_vanilla/hooks/skills/actives/estoc_stab_skill.nut:3`, vanilla `scripts/skills/actives/estoc_stab_skill.nut:57`

```squirrel
// vanilla
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult = this.Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = 4;
  }
}
// MV
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost -= 1;
  }
}
```

## execute_skill

MV `mod_modular_vanilla/hooks/skills/actives/execute_skill.nut:3`, vanilla `scripts/skills/actives/execute_skill.nut:93`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## exesword_decapitate

MV `mod_modular_vanilla/hooks/skills/actives/exesword_decapitate.nut:3`, vanilla `scripts/skills/actives/exesword_decapitate.nut:114`

```squirrel
// vanilla
{
  if (this.m.ApplySwordMastery)
  {
    this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  }
  else
  {
    this.m.FatigueCostMult = _properties.IsSpecializedInCleavers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  }
}
// MV
{
  if (this.m.ApplySwordMastery)
  {
    if (_properties.IsSpecializedInSwords)
    {
      this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    }
  }
  else if (_properties.IsSpecializedInCleavers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## fire_handgonne_skill

MV `mod_modular_vanilla/hooks/skills/actives/fire_handgonne_skill.nut:3`, vanilla `scripts/skills/actives/fire_handgonne_skill.nut:281`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCrossbows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInCrossbows)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## flail_skill

MV `mod_modular_vanilla/hooks/skills/actives/flail_skill.nut:3`, vanilla `scripts/skills/actives/flail_skill.nut:57`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## footwork

MV `mod_modular_vanilla/hooks/skills/actives/footwork.nut:3`, vanilla `scripts/skills/actives/footwork.nut:126`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsFleetfooted ? 0.5 : 1.0;

  if (this.getContainer().getActor().getSkills().hasSkill("effects.goblin_grunt_potion"))
  {
    this.m.ActionPointCost = 2;
  }
}
// MV
{
  if (_properties.IsFleetfooted)
  {
    this.m.FatigueCostMult *= 0.5;

    if (this.getContainer().hasSkill("effects.goblin_grunt_potion"))
    {
      this.m.ActionPointCost = ::Math.min(this.m.ActionPointCost, ::Math.max(1, this.m.ActionPointCost - 2));
    }
  }
}
```

## gash_skill

MV `mod_modular_vanilla/hooks/skills/actives/gash_skill.nut:3`, vanilla `scripts/skills/actives/gash_skill.nut:96`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## ghost_overhead_strike

MV `mod_modular_vanilla/hooks/skills/actives/ghost_overhead_strike.nut:3`, vanilla `scripts/skills/actives/ghost_overhead_strike.nut:43`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## ghost_split_skill

MV `mod_modular_vanilla/hooks/skills/actives/ghost_split_skill.nut:3`, vanilla `scripts/skills/actives/ghost_split_skill.nut:61`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## ghost_swing_skill

MV `mod_modular_vanilla/hooks/skills/actives/ghost_swing_skill.nut:3`, vanilla `scripts/skills/actives/ghost_swing_skill.nut:60`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## hail_skill

MV `mod_modular_vanilla/hooks/skills/actives/hail_skill.nut:3`, vanilla `scripts/skills/actives/hail_skill.nut:76`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.IsShieldRelevant = !_properties.IsSpecializedInFlails;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.IsShieldRelevant = false;
  }
  else
  {
    this.m.IsShieldRelevant = true;
  }
}
```

## hammer

MV `mod_modular_vanilla/hooks/skills/actives/hammer.nut:3`, vanilla `scripts/skills/actives/hammer.nut:62`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInHammers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInHammers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## hook

MV `mod_modular_vanilla/hooks/skills/actives/hook.nut:3`, vanilla `scripts/skills/actives/hook.nut:108`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
}
// MV
{
  if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## ignite_firelance_skill

MV `mod_modular_vanilla/hooks/skills/actives/ignite_firelance_skill.nut:3`, vanilla `scripts/skills/actives/ignite_firelance_skill.nut:178`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCrossbows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInCrossbows)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## impale

MV `mod_modular_vanilla/hooks/skills/actives/impale.nut:3`, vanilla `scripts/skills/actives/impale.nut:76`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
}
// MV
{
  if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## knock_back

MV `mod_modular_vanilla/hooks/skills/actives/knock_back.nut:3`, vanilla `scripts/skills/actives/knock_back.nut:129`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsProficientWithShieldSkills ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsProficientWithShieldSkills)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## knock_out

MV `mod_modular_vanilla/hooks/skills/actives/knock_out.nut:3`, vanilla `scripts/skills/actives/knock_out.nut:83`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInMaces ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInMaces)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## knock_over_skill

MV `mod_modular_vanilla/hooks/skills/actives/knock_over_skill.nut:3`, vanilla `scripts/skills/actives/knock_over_skill.nut:101`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInMaces ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInMaces)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## lash_skill

MV `mod_modular_vanilla/hooks/skills/actives/lash_skill.nut:3`, vanilla `scripts/skills/actives/lash_skill.nut:69`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.IsShieldRelevant = !_properties.IsSpecializedInFlails;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.IsShieldRelevant = false;
  }
  else
  {
    this.m.IsShieldRelevant = true;
  }
}
```

## lunge_skill

MV `mod_modular_vanilla/hooks/skills/actives/lunge_skill.nut:3`, vanilla `scripts/skills/actives/lunge_skill.nut:129`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## overhead_strike

MV `mod_modular_vanilla/hooks/skills/actives/overhead_strike.nut:3`, vanilla `scripts/skills/actives/overhead_strike.nut:111`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## perforate_skill

MV `mod_modular_vanilla/hooks/skills/actives/perforate_skill.nut:3`, vanilla `scripts/skills/actives/perforate_skill.nut:66`

```squirrel
// vanilla
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult = this.Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = 5;
  }
}
// MV
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost -= 1;
  }
}
```

## pound

MV `mod_modular_vanilla/hooks/skills/actives/pound.nut:3`, vanilla `scripts/skills/actives/pound.nut:121`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## prong_skill

MV `mod_modular_vanilla/hooks/skills/actives/prong_skill.nut:3`, vanilla `scripts/skills/actives/prong_skill.nut:76`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSpears ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSpears)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## puncture

MV `mod_modular_vanilla/hooks/skills/actives/puncture.nut:3`, vanilla `scripts/skills/actives/puncture.nut:73`

```squirrel
// vanilla
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult = this.Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = 3;
  }
}
// MV
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.m.ActionPointCost > 1)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## quick_shot

MV `mod_modular_vanilla/hooks/skills/actives/quick_shot.nut:3`, vanilla `scripts/skills/actives/quick_shot.nut:154`

```squirrel
// vanilla
{
  this.m.MaxRange = this.m.Item.getRangeMax() - 1 + (_properties.IsSpecializedInBows ? 1 : 0);
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  this.m.FatigueCostMult = _properties.IsSpecializedInBows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInBows)
  {
    this.m.MaxRange += 1;
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## reap_skill

MV `mod_modular_vanilla/hooks/skills/actives/reap_skill.nut:3`, vanilla `scripts/skills/actives/reap_skill.nut:73`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
}
// MV
{
  if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## reload_bolt

MV `mod_modular_vanilla/hooks/skills/actives/reload_bolt.nut:3`, vanilla `scripts/skills/actives/reload_bolt.nut:114`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCrossbows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInCrossbows)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## reload_handgonne_skill

MV `mod_modular_vanilla/hooks/skills/actives/reload_handgonne_skill.nut:3`, vanilla `scripts/skills/actives/reload_handgonne_skill.nut:114`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCrossbows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.ActionPointCost = _properties.IsSpecializedInCrossbows ? 6 : 9;
}
// MV
{
  if (_properties.IsSpecializedInCrossbows)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = ::Math.min(this.m.ActionPointCost, ::Math.max(1, this.m.ActionPointCost - 3));
  }
}
```

## repel

MV `mod_modular_vanilla/hooks/skills/actives/repel.nut:3`, vanilla `scripts/skills/actives/repel.nut:119`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
}
// MV
{
  if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## riposte

MV `mod_modular_vanilla/hooks/skills/actives/riposte.nut:3`, vanilla `scripts/skills/actives/riposte.nut:70`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## rotation

MV `mod_modular_vanilla/hooks/skills/actives/rotation.nut:3`, vanilla `scripts/skills/actives/rotation.nut:68`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsFleetfooted ? 0.5 : 1.0;

  if (this.getContainer().getActor().getSkills().hasSkill("effects.goblin_grunt_potion"))
  {
    this.m.ActionPointCost = 2;
  }
}
// MV
{
  if (_properties.IsFleetfooted)
  {
    this.m.FatigueCostMult *= 0.5;

    if (this.getContainer().hasSkill("effects.goblin_grunt_potion"))
    {
      this.m.ActionPointCost = ::Math.min(this.m.ActionPointCost, ::Math.max(1, this.m.ActionPointCost - 2));
    }
  }
}
```

## round_swing

MV `mod_modular_vanilla/hooks/skills/actives/round_swing.nut:3`, vanilla `scripts/skills/actives/round_swing.nut:77`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInAxes ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInAxes)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## rupture

MV `mod_modular_vanilla/hooks/skills/actives/rupture.nut:3`, vanilla `scripts/skills/actives/rupture.nut:100`  
**Differs:** fields written: vanilla [], MV ['ActionPointCost']

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## shatter_skill

MV `mod_modular_vanilla/hooks/skills/actives/shatter_skill.nut:3`, vanilla `scripts/skills/actives/shatter_skill.nut:184`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInHammers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInHammers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## shieldwall

MV `mod_modular_vanilla/hooks/skills/actives/shieldwall.nut:3`, vanilla `scripts/skills/actives/shieldwall.nut:88`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsProficientWithShieldWall || _properties.IsProficientWithShieldSkills ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsProficientWithShieldWall || _properties.IsProficientWithShieldSkills)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## shoot_bolt

MV `mod_modular_vanilla/hooks/skills/actives/shoot_bolt.nut:13`, vanilla `scripts/skills/actives/shoot_bolt.nut:149`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCrossbows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.DirectDamageMult = _properties.IsSpecializedInCrossbows ? 0.7 : 0.5;
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInCrossbows)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.DirectDamageMult += 0.2;
  }
}
```

## shoot_stake

MV `mod_modular_vanilla/hooks/skills/actives/shoot_stake.nut:3`, vanilla `scripts/skills/actives/shoot_stake.nut:166`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCrossbows ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.DirectDamageMult = _properties.IsSpecializedInCrossbows ? 0.7 : 0.5;
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInCrossbows)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.DirectDamageMult += 0.2;
  }
}
```

## skewer_skill

MV `mod_modular_vanilla/hooks/skills/actives/skewer_skill.nut:3`, vanilla `scripts/skills/actives/skewer_skill.nut:63`

```squirrel
// vanilla
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult = this.Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = 5;
  }
}
// MV
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost -= 1;
  }
}
```

## slash

MV `mod_modular_vanilla/hooks/skills/actives/slash.nut:3`, vanilla `scripts/skills/actives/slash.nut:62`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## slash_lightning

MV `mod_modular_vanilla/hooks/skills/actives/slash_lightning.nut:3`, vanilla `scripts/skills/actives/slash_lightning.nut:109`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## sling_stone_skill

MV `mod_modular_vanilla/hooks/skills/actives/sling_stone_skill.nut:3`, vanilla `scripts/skills/actives/sling_stone_skill.nut:136`

```squirrel
// vanilla
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## smite_skill

MV `mod_modular_vanilla/hooks/skills/actives/smite_skill.nut:3`, vanilla `scripts/skills/actives/smite_skill.nut:96`

```squirrel
// vanilla
{
  function onAfterUpdate( _properties )
  {
    if (this.m.IsPolearm)
    {
      this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
      this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
    }
    else
    {
      this.m.FatigueCostMult = _properties.IsSpecializedInHammers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
    }
  }

}
// MV
{
  if (this.m.IsPolearm)
  {
    if (_properties.IsSpecializedInPolearms)
    {
      this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
      if (this.getBaseValue("ActionPointCost") > 5)
      {
        this.m.ActionPointCost -= 1;
      }
    }
  }
  else if (_properties.IsSpecializedInHammers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## spearwall

MV `mod_modular_vanilla/hooks/skills/actives/spearwall.nut:3`, vanilla `scripts/skills/actives/spearwall.nut:74`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSpears ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSpears)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## split

MV `mod_modular_vanilla/hooks/skills/actives/split.nut:3`, vanilla `scripts/skills/actives/split.nut:77`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## split_axe

MV `mod_modular_vanilla/hooks/skills/actives/split_axe.nut:3`, vanilla `scripts/skills/actives/split_axe.nut:57`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInAxes ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInAxes)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## split_man

MV `mod_modular_vanilla/hooks/skills/actives/split_man.nut:3`, vanilla `scripts/skills/actives/split_man.nut:110`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInAxes ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInAxes)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## split_shield

MV `mod_modular_vanilla/hooks/skills/actives/split_shield.nut:3`, vanilla `scripts/skills/actives/split_shield.nut:90`  
**Differs:** constants: vanilla ['Const.ItemSlot.Mainhand'], MV []; fields written: vanilla ['ActionPointCost'], MV []

```squirrel
// vanilla
{
  this.m.FatigueCostMult = this.m.ApplyAxeMastery && _properties.IsSpecializedInAxes ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;

  if (this.getContainer().getActor().getItems().getItemAtSlot(this.Const.ItemSlot.Mainhand) != null && this.getContainer().getActor().getItems().getItemAtSlot(this.Const.ItemSlot.Mainhand).getBlockedSlotType() != null)
  {
    this.m.ActionPointCost = 6;
  }
  else
  {
    this.m.ActionPointCost = 4;
  }
}
// MV
{
  if (this.isAxeMasteryApplied() && _properties.IsSpecializedInAxes)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## stab

MV `mod_modular_vanilla/hooks/skills/actives/stab.nut:3`, vanilla `scripts/skills/actives/stab.nut:45`

```squirrel
// vanilla
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult = this.Const.Combat.WeaponSpecFatigueMult;
    this.m.ActionPointCost = 3;
  }
}
// MV
{
  if (_properties.IsSpecializedInDaggers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.m.ActionPointCost > 1)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## strike_down_skill

MV `mod_modular_vanilla/hooks/skills/actives/strike_down_skill.nut:3`, vanilla `scripts/skills/actives/strike_down_skill.nut:79`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInMaces ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInMaces)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## strike_skill

MV `mod_modular_vanilla/hooks/skills/actives/strike_skill.nut:3`, vanilla `scripts/skills/actives/strike_skill.nut:113`

```squirrel
// vanilla
{
  if (this.m.ApplyAxeMastery)
  {
    this.m.FatigueCostMult = _properties.IsSpecializedInAxes ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  }
  else
  {
    this.m.FatigueCostMult = _properties.IsSpecializedInPolearms ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
    this.m.ActionPointCost = _properties.IsSpecializedInPolearms ? 5 : 6;
  }
}
// MV
{
  if (this.m.ApplyAxeMastery)
  {
    if (_properties.IsSpecializedInAxes)
    {
      this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    }
  }
  else if (_properties.IsSpecializedInPolearms)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
    if (this.getBaseValue("ActionPointCost") > 5)
    {
      this.m.ActionPointCost -= 1;
    }
  }
}
```

## swing

MV `mod_modular_vanilla/hooks/skills/actives/swing.nut:3`, vanilla `scripts/skills/actives/swing.nut:75`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSwords ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSwords)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## thresh

MV `mod_modular_vanilla/hooks/skills/actives/thresh.nut:3`, vanilla `scripts/skills/actives/thresh.nut:85`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInFlails ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInFlails)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_acid_flask

MV `mod_modular_vanilla/hooks/skills/actives/throw_acid_flask.nut:3`, vanilla `scripts/skills/actives/throw_acid_flask.nut:106`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_axe

MV `mod_modular_vanilla/hooks/skills/actives/throw_axe.nut:3`, vanilla `scripts/skills/actives/throw_axe.nut:141`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_balls

MV `mod_modular_vanilla/hooks/skills/actives/throw_balls.nut:3`, vanilla `scripts/skills/actives/throw_balls.nut:125`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_daze_bomb_skill

MV `mod_modular_vanilla/hooks/skills/actives/throw_daze_bomb_skill.nut:3`, vanilla `scripts/skills/actives/throw_daze_bomb_skill.nut:98`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_fire_bomb_skill

MV `mod_modular_vanilla/hooks/skills/actives/throw_fire_bomb_skill.nut:3`, vanilla `scripts/skills/actives/throw_fire_bomb_skill.nut:104`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_holy_water

MV `mod_modular_vanilla/hooks/skills/actives/throw_holy_water.nut:3`, vanilla `scripts/skills/actives/throw_holy_water.nut:105`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_javelin

MV `mod_modular_vanilla/hooks/skills/actives/throw_javelin.nut:3`, vanilla `scripts/skills/actives/throw_javelin.nut:153`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
}
// MV
{
  this.m.AdditionalAccuracy = this.m.Item.getAdditionalAccuracy();
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_net

MV `mod_modular_vanilla/hooks/skills/actives/throw_net.nut:3`, vanilla `scripts/skills/actives/throw_net.nut:62`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_smoke_bomb_skill

MV `mod_modular_vanilla/hooks/skills/actives/throw_smoke_bomb_skill.nut:3`, vanilla `scripts/skills/actives/throw_smoke_bomb_skill.nut:109`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## throw_spear_skill

MV `mod_modular_vanilla/hooks/skills/actives/throw_spear_skill.nut:3`, vanilla `scripts/skills/actives/throw_spear_skill.nut:125`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInThrowing ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInThrowing)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## thrust

MV `mod_modular_vanilla/hooks/skills/actives/thrust.nut:3`, vanilla `scripts/skills/actives/thrust.nut:59`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInSpears ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInSpears)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

## whip_skill

MV `mod_modular_vanilla/hooks/skills/actives/whip_skill.nut:3`, vanilla `scripts/skills/actives/whip_skill.nut:80`

```squirrel
// vanilla
{
  this.m.FatigueCostMult = _properties.IsSpecializedInCleavers ? this.Const.Combat.WeaponSpecFatigueMult : 1.0;
}
// MV
{
  if (_properties.IsSpecializedInCleavers)
  {
    this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
  }
}
```

# Not converted

1 vanilla functions still set one of these fields absolutely: ActionPointCost, FatigueCost, FatigueCostMult, MinRange, MaxRange.

## scripts/skills/actives/gore_skill :: onUpdate

`scripts/skills/actives/gore_skill.nut:105`, sets MaxRange

```squirrel
{
  _properties.DamageRegularMin += 100;
  _properties.DamageRegularMax += 130;
  _properties.DamageArmorMult *= 0.75;

  if (this.Time.getRound() == 1)
  {
    this.m.MaxRange = 10;
  }
  else
  {
    this.m.MaxRange = 6;
  }
}
```
