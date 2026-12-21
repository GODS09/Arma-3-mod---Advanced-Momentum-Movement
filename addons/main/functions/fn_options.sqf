// Индексы 0–17 сохраняют назначение из 0.1.1.
[
    amm_slideMinKmh / 3.6, amm_slideMaxTime, amm_slideFriction, amm_vertical,
    amm_jumpBoost / 100, amm_hopBonus / 100, amm_window, amm_buffer,
    [0, amm_turn] select amm_airControl, [0, amm_accel] select amm_airControl,
    [amm_limit / 3.6, -1] select amm_unlimited, amm_autoHop, amm_probe,
    amm_slideStart / 100, 180 * amm_slideSteer, amm_groundFriction, amm_airFriction,
    [0,amm_brake] select amm_activeBrake, amm_sliding, amm_downhill, amm_slopeGravity,
    amm_minSlope, amm_slopeStart, amm_slideOnLand, amm_slideBuffer, amm_resistance,
    amm_maxSlope, amm_slideStop
]
