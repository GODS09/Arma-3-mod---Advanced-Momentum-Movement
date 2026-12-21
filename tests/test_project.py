"""Статические инварианты исходников, упаковки и протокола наблюдателя."""
from pathlib import Path
import re
import unittest

from tools.build import ADDON, ROOT, VERSION
from tools.observer import compare

FUNCTIONS = ADDON / "functions"
CONFIG = (ADDON / "config.cpp").read_text(encoding="utf-8")
SQF = {f.stem[3:]: f.read_text(encoding="utf-8") for f in FUNCTIONS.glob("fn_*.sqf")}


class Project(unittest.TestCase):
    def test_registration_and_paths(self):
        self.assertTrue(SQF)
        declarations = CONFIG.split("class main {", 1)[1].split("\n        };", 1)[0]
        self.assertCountEqual(re.findall(r"class\s+(\w+)\s*\{", declarations), SQF.keys())
        self.assertIn(r'file = "\x\amm\addons\main\functions";', declarations)
        self.assertEqual((ADDON / "$PBOPREFIX$").read_text().strip(), r"x\amm\addons\main")
        self.assertIn(VERSION, (ROOT / "mod.cpp").read_text(encoding="utf-8"))
        self.assertIn("class amm_main", CONFIG)
        for dep in ("cba_xeh", "cba_common", "cba_settings", "cba_keybinding"):
            self.assertIn(f'"{dep}"', CONFIG)
        for name in re.findall(r"\bamm_fnc_(\w+)", CONFIG + "\n".join(SQF.values())):
            self.assertIn(name, SQF)

    def test_client_only(self):
        forbidden = re.compile(
            r"\b(?:remoteExec\w*|publicVariable\w*|setPos\w*|allowDamage|disableCollisionWith|"
            r"enableSimulation\w*|playMove\w*|switchMove|createUnit|selectPlayer|callExtension|"
            r"CBA_fnc_(?:global|remote|server|target|owner)\w+)\b", re.I)
        for file in ADDON.rglob("*"):
            if "tests" in file.parts or file.suffix not in (".cpp", ".hpp", ".sqf", ".inc"):
                continue
            source = file.read_text(encoding="utf-8")
            self.assertNotRegex(source, forbidden, str(file))
            for assignment in re.findall(r"\bsetVariable\s*\[([^\]]+)\]", source, re.I):
                self.assertEqual(assignment.count(","), 1, str(file))
        self.assertIn("_category, _value, 0] call CBA_fnc_addSetting", SQF["preInit"])
        self.assertIn("hasInterface", SQF["postInit"])
        self.assertNotIn("isServer", SQF["postInit"])
        for check in ("hasInterface", "player", "local _unit", "isPlayer", "isRemoteControlling"):
            self.assertIn(check, SQF["blocked"])

    def test_one_writer_and_cleanup(self):
        all_code = "\n".join(SQF.values())
        self.assertEqual(all_code.count(" setVelocity "), 1)
        self.assertEqual(all_code.count("call CBA_fnc_addPerFrameHandler"), 1)
        self.assertIn("call CBA_fnc_removePerFrameHandler", SQF["shutdown"])
        self.assertIn("call amm_fnc_blocked", SQF["apply"])
        self.assertIn("diag_frameNo", SQF["apply"])
        for state in ("amm_press", "amm_jumpHeld", "amm_slideHeld", "amm_state", "amm_trace", "amm_unit"):
            self.assertIn(state, SQF["reset"])
        for name in ("step", "steer", "impulse", "damp", "impact", "landing"):
            self.assertNotRegex(SQF[name], r"\b(?:player|velocity|time|missionNamespace|setVelocity|diag_tickTime|inputAction)\b")

    def test_damage_observers(self):
        hooks = SQF["damageHooks"]
        for event in ("HandleDamage", "Hit"):
            self.assertIn(f'addEventHandler ["{event}"', hooks)
            self.assertIn(f'removeEventHandler ["{event}"', hooks)
        self.assertIn('getEventHandlerInfo ["HandleDamage"', hooks)
        self.assertRegex(hooks, r'"HandleDamage",_this\] call amm_fnc_damageEvent;\s+nil\s+}')
        self.assertIn("[objNull] call amm_fnc_damageHooks", SQF["reset"])
        self.assertNotRegex("\n".join(SQF.values()),
                            r"(?i)\b(?:setDamage|setHit\w*|allowDamage|removeAllEventHandlers|setUnitPos\w*)\b")
        for name in ("damageEvent", "damageHooks", "contactLog"):
            self.assertNotIn("amm_fnc_apply", SQF[name])

    def test_settings_and_version(self):
        settings = re.findall(r'\["(amm_\w+)","(?:CHECKBOX|LIST|SLIDER)","([^"]*)","([^"]*)",', SQF["preInit"])
        self.assertEqual(len(settings), len(re.findall(r'"(?:CHECKBOX|LIST|SLIDER)"', SQF["preInit"])))
        self.assertGreaterEqual(len(settings), 25)
        self.assertEqual(len(set(k for k, _, _ in settings)), len(settings))
        for key, label, hint in settings:
            self.assertRegex(label, "[А-Яа-я]", key)
            self.assertRegex(hint, "[А-Яа-я]", key)
        config = (ROOT / ".hemtt/project.toml").read_text(encoding="utf-8")
        self.assertEqual(".".join(re.findall(r"^(?:major|minor|patch) = (\d+)", config, re.M)), VERSION)
        self.assertIn('inputAction "MoveBack"', SQF["sample"])

    def test_no_game_assets_or_keys(self):
        for path in ADDON.rglob("*"):
            self.assertNotIn(path.suffix.lower(), (".pbo", ".dll", ".biprivatekey", ".bisign", ".rpt"))
        self.assertIn(".hemttprivatekey", (ROOT / ".gitignore").read_text())


class Observer(unittest.TestCase):
    def setUp(self):
        self.rows = [dict(mode=mode, run=i, a_s=t, b_s=t) for mode, t in (("sprint",10),("amm",8)) for i in (1,2,3)]

    def test_exact_threshold(self):
        base, active, gain, metrics, ok = compare(self.rows, 100)
        self.assertEqual((base, active), (10, 8))
        self.assertAlmostEqual(gain, 20)
        self.assertTrue(ok)
        self.assertEqual(len(metrics), 6)

    def test_disagreement_or_no_gain(self):
        self.rows[-1]["a_s"] = 6
        self.assertFalse(compare(self.rows, 100)[-1])
        for row in self.rows[-3:]:
            row["a_s"] = row["b_s"] = 9
        self.assertFalse(compare(self.rows, 100)[-1])

    def test_reject_incomplete_or_invalid(self):
        for rows in (self.rows[:-1], self.rows + self.rows[:1], [dict(self.rows[0], a_s="nan")] + self.rows[1:]):
            with self.assertRaises(ValueError):
                compare(rows, 100)
