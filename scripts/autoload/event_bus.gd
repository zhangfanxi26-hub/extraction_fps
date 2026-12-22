extends Node
signal item_extracted(item_id: StringName, count: int)
signal item_delivered(item_id: StringName, count: int)
signal enemy_killed(enemy_id: StringName, faction_id: StringName)
signal area_entered(area_id: StringName)
signal interaction_done(target_id: StringName)
signal player_extracted(extract_id: StringName)
signal player_died()
signal player_timed_out()
signal flood_warning
signal flood_started
