// Внутри расчёта — метры, секунды, градусы и доли.
[
    amm_slideMinKmh / 3.6, amm_slideDuration, amm_slideFriction, amm_vertical,
    amm_jumpBoost / 100, amm_hopBonus / 100, amm_window, amm_buffer,
    [0, amm_turn] select amm_airControl, [0, amm_accel] select amm_airControl,
    [amm_limit / 3.6, -1] select amm_unlimited, amm_autoHop, amm_probe,
    amm_slideStart / 100, amm_slideTurn, amm_groundFriction, amm_airFriction, amm_brake
]
