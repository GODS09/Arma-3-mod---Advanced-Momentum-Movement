// Размерности внутри расчёта — метры, секунды, градусы и доли.
[
    amm_minSpeed, amm_duration, amm_friction, amm_vertical,
    amm_slideBonus / 100, amm_hopBonus / 100, amm_window, amm_buffer,
    [0, amm_turn] select amm_airControl, [0, amm_accel] select amm_airControl,
    [amm_limit / 3.6, -1] select amm_unlimited, amm_autoHop, amm_probe
]
