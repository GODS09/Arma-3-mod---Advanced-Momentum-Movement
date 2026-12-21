// Точное решение ds/dt = -k*s - b до остановки. Вертикаль задаёт игра.
params ["_v","_dt","_k","_brake"];
private _s = _v distance2D [0,0];
if (_s == 0) exitWith {_v};
private _factor = exp (-_k * _dt);
private _span = _dt;
if (_k > 0.0001) then { _span = (1 - _factor) / _k };
private _scale = (_factor - _brake * _span / _s) max 0;
[(_v select 0) * _scale,(_v select 1) * _scale,_v select 2]
