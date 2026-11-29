import subprocess
import unittest
from pathlib import Path

DOTS_II = Path(__file__).resolve().parents[2]
HYPR_RULES = Path(__file__).resolve().parents[5] / ".config" / "hypr" / "hyprland" / "rules.lua"


class End4SyncPortsContractTests(unittest.TestCase):
    def test_weak_anti_flashbang_shader_and_cycle_wiring(self):
        weak_glsl = DOTS_II / "assets" / "shaders" / "anti-flashbang-weak.glsl"
        self.assertTrue(weak_glsl.is_file())
        self.assertIn("float y = x*0.42;", weak_glsl.read_text(encoding="utf-8"))

        screen_shader = (DOTS_II / "services" / "ScreenShader.qml").read_text(encoding="utf-8")
        self.assertIn('"anti-flashbang", "anti-flashbang-weak"', screen_shader)
        self.assertIn('assets/shaders/anti-flashbang-weak.glsl', screen_shader)
        self.assertIn('case "anti-flashbang-weak":', screen_shader)

        anti_flash = (DOTS_II / "services" / "HyprlandAntiFlashbangShader.qml").read_text(encoding="utf-8")
        for needle in ('weakShaderName: "anti-flashbang-weak"', "function enableWeak()", "function cycle()", "root.weak || ScreenShader.activeName === root.shaderName"):
            self.assertIn(needle, anti_flash)

        toggle = (DOTS_II / "modules" / "common" / "models" / "quickToggles" / "AntiFlashbangToggle.qml").read_text(encoding="utf-8")
        self.assertIn("HyprlandAntiFlashbangShader.cycle()", toggle)
        self.assertIn('"sunny_snowing"', toggle)

    def test_system_info_manjaro_and_quotes(self):
        sys_info = (DOTS_II / "services" / "SystemInfo.qml").read_text(encoding="utf-8")
        self.assertIn('case "manjaro": distroIcon = "manjaro-symbolic"; break;', sys_info)
        self.assertIn("PRETTY_NAME=['\"]", sys_info)
        self.assertIn("LOGO=['\"]?", sys_info)
        self.assertTrue((DOTS_II / "assets" / "icons" / "manjaro-symbolic.svg").is_file())

    def test_search_item_selected_escapes_html(self):
        search_item = (DOTS_II / "modules" / "ii" / "overview" / "SearchItem.qml").read_text(encoding="utf-8")
        self.assertIn("text: root.isSelected ? StringUtils.escapeHtml(root.itemName) : root.displayContent", search_item)

    def test_hyprland_rules_suppress_maximize(self):
        rules = HYPR_RULES.read_text(encoding="utf-8")
        self.assertIn('suppress_event = "maximize"', rules)

    def test_switchwall_mode_suffix_resolution_script_syntax(self):
        switchwall = DOTS_II / "scripts" / "colors" / "switchwall.sh"
        src = switchwall.read_text(encoding="utf-8")
        self.assertIn('new_imgpath="${imgdir}/${stripped_name}-${mode_flag}${imgext}"', src)
        self.assertIn('-n "$variant_switched"', src)
        res = subprocess.run(["bash", "-n", str(switchwall)], text=True, capture_output=True)
        self.assertEqual(res.returncode, 0, res.stderr)


if __name__ == "__main__":
    unittest.main()
