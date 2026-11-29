extends Node
## Global signal bus decoupling simulation systems, world entities, and UI scenes.

# --- Core Required Signals ---
signal day_ended(report_data: Dictionary)
signal cash_changed(new_cash: float)
signal business_updated()
signal employee_incident(message: String)
signal customer_spawned(is_happy: bool)

# --- Extended Gameplay & Lifecycle Signals ---
signal day_started(day_number: int)
signal time_updated(day: int, hour: int, minute: int)
signal hr_updated()
signal market_event(title: String, description: String)
signal bankruptcy_warning(deficit: float, consecutive_days: int)
signal game_over(reason: String)
signal freelance_completed(job_title: String, earned: float, energy_spent: float)
signal notification_pushed(message: String, severity: String)
signal game_loaded()
