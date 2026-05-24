from omni.isaac.kit import SimulationApp
simulation_app = SimulationApp({"headless": True})
from omni.isaac.core.utils.nucleus import get_assets_root_path
print("=== ASSETS ROOT PATH IS ===")
print(get_assets_root_path())
print("===========================")
simulation_app.close()
