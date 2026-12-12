#include <amxmodx>
#include <amxmisc>
#include <fakemeta>
#include <engine>
#include <hamsandwich>
#include <fun>

#pragma semicolon   1
#pragma dynamic     32768

//tasks
#define TASKID_ENABLESURVIVAL			878749
#define TASKID_INITIALREINFORCEMENTS 	485879
#define TASKID_REINFORCEMENTCOOLDOWN 	785642
#define TASKID_SPAWNPROTECT 			874298
#define TASKID_UNSTUCK 					154777
#define TASKID_CLIENTDISCONNECTED_AFTER 187518
#define TASKID_CLOCKFUNCTION			781845
#define TASKID_TRIGGERVOTEENTITY		578875
#define TASKID_INFOACTIVATEDCOOLDOWN	874187
#define TASKID_PLAYERSPAWN_POST_AFTER	378487
#define TASKID_SAFEPOSITION				521893
#define TASKID_BEACONSPAWN				698214

#define PLUGIN_NAME						"Sven Co-op Alternative Survival Mode Management"
#define PLUGIN_VERSION					"RC-26w50b"
#define PLUGIN_AUTHOR					"szGabu"

#define NATIVE_SURV_STARTING_MSG		"Survival mode starting in "

#define RESPAWN_CLASSNAME				"trigger_respawn"
#define RESPAWN_TARGETNAME				"amxx_sadvsurv_marisakirisame"

#define RELAY_CLASSNAME					"trigger_relay"
#define RELAY_TARGETNAME				"amxx_sadvsurv_hakureireimu"

#define GAMEOVER_VOTE_CLASSNAME			"trigger_vote"
#define GAMEOVER_VOTE_TARGETNAME		"amxx_sadvsurv_sanaekochiya"

#define RESTART_CLASSNAME				"trigger_vote"
#define RESTART_TARGETNAME				"amxx_sadvsurv_cirno"

#define GAMEEND_CLASSNAME				"game_end"
#define GAMEEND_TARGETNAME				"amxx_sadvsurv_sakuyaizayoi"

#define EMERGENCY_SPAWN_TARGETNAME		"amxx_sadvsurv_rinkaenbyou"

// revive beacon, an info_target that the game is tricked into treating as a revivable ally
#define BEACON_CLASSNAME				"info_target"
#define BEACON_TARGETNAME				"amxx_sadvsurv_chimatatenkyuu"

#define BEACON_MODEL					"models/custom/res_beacon.mdl"
#define BEACON_SOUND					"buttons/bell1.wav"

#define BEACON_SOUND_PITCH				50
#define BEACON_SOUND_INTERVAL			5.0
#define BEACON_SPAWN_DELAY				3.0		// seconds after death before we decide if a beacon is needed

#define SF_RESPAWN_DEADONLY				2
#define SF_RESPAWN_DONTMOVE				4

#define SF_CHECKPOINT_REUSABLE 			1	//This checkpoint is reusable
#define SF_CHECKPOINT_STARTINACTIVE		2	//This checkpoint starts disabled, trigger to enable
#define SF_DONT_EQUIP_SPAWNED			4	//Disable spawned players from triggering game_player_equips

/* Player Start Spawn Flags */
#define SF_SPAWN_START_OFF				2

/* Private Data - Update might be required when new version comes. */
#define m_pPlayer 						420
#define g_iUnixDiff 					16

#define IsValidUserIndex(%1)            (1 <= (%1) <= MaxClients)

/* Safe position tracking (used to place revive beacons for players whose body is unreachable) */
#define SAFEPOS_HISTORY_SIZE			6		// how many safe samples we keep per player
#define SAFEPOS_SAMPLE_INTERVAL			0.5		// seconds between samples
#define SAFEPOS_PREFERRED_AGE			0.5		// prefer a sample at least this old at death time (the newest one is often the ledge they slipped off)
#define SAFEPOS_MAX_SPEED				400.0	// ignore samples while moving faster than this (being launched, sliding, etc)
#define SAFEPOS_FLOOR_TRACE_DIST		24.0	// how far below the feet a corner trace may go and still count as floor (step height + margin)
#define SAFEPOS_CORNER_INSET			1.0		// pull the corner traces in a bit so they don't start inside an adjacent wall
#define SAFEPOS_DROP_DIST				256.0	// how far down we look for a floor when we had to nudge a position

new const Float:g_fSize[][3] = {
	{0.0, 0.0, 1.0}, {0.0, 0.0, -1.0}, {0.0, 1.0, 0.0}, {0.0, -1.0, 0.0}, {1.0, 0.0, 0.0}, {-1.0, 0.0, 0.0}, {-1.0, 1.0, 1.0}, {1.0, 1.0, 1.0}, {1.0, -1.0, 1.0}, {1.0, 1.0, -1.0}, {-1.0, -1.0, 1.0}, {1.0, -1.0, -1.0}, {-1.0, 1.0, -1.0}, {-1.0, -1.0, -1.0},
	{0.0, 0.0, 2.0}, {0.0, 0.0, -2.0}, {0.0, 2.0, 0.0}, {0.0, -2.0, 0.0}, {2.0, 0.0, 0.0}, {-2.0, 0.0, 0.0}, {-2.0, 2.0, 2.0}, {2.0, 2.0, 2.0}, {2.0, -2.0, 2.0}, {2.0, 2.0, -2.0}, {-2.0, -2.0, 2.0}, {2.0, -2.0, -2.0}, {-2.0, 2.0, -2.0}, {-2.0, -2.0, -2.0},
	{0.0, 0.0, 3.0}, {0.0, 0.0, -3.0}, {0.0, 3.0, 0.0}, {0.0, -3.0, 0.0}, {3.0, 0.0, 0.0}, {-3.0, 0.0, 0.0}, {-3.0, 3.0, 3.0}, {3.0, 3.0, 3.0}, {3.0, -3.0, 3.0}, {3.0, 3.0, -3.0}, {-3.0, -3.0, 3.0}, {3.0, -3.0, -3.0}, {-3.0, 3.0, -3.0}, {-3.0, -3.0, -3.0},
	{0.0, 0.0, 4.0}, {0.0, 0.0, -4.0}, {0.0, 4.0, 0.0}, {0.0, -4.0, 0.0}, {4.0, 0.0, 0.0}, {-4.0, 0.0, 0.0}, {-4.0, 4.0, 4.0}, {4.0, 4.0, 4.0}, {4.0, -4.0, 4.0}, {4.0, 4.0, -4.0}, {-4.0, -4.0, 4.0}, {4.0, -4.0, -4.0}, {-4.0, 4.0, -4.0}, {-4.0, -4.0, -4.0},
	{0.0, 0.0, 5.0}, {0.0, 0.0, -5.0}, {0.0, 5.0, 0.0}, {0.0, -5.0, 0.0}, {5.0, 0.0, 0.0}, {-5.0, 0.0, 0.0}, {-5.0, 5.0, 5.0}, {5.0, 5.0, 5.0}, {5.0, -5.0, 5.0}, {5.0, 5.0, -5.0}, {-5.0, -5.0, 5.0}, {5.0, -5.0, -5.0}, {-5.0, 5.0, -5.0}, {-5.0, -5.0, -5.0}
};

new const g_szMonsterList[][] = {
	"monster_alien_babyvoltigore",
	"monster_alien_controller",
	"monster_alien_grunt",
	"monster_alien_slave",
	"monster_alien_tor",
	"monster_alien_voltigore",
	"monster_apache",
	"monster_assassin_repel",
	"monster_babycrab",
	"monster_babygarg",
	"monster_barnacle",
	"monster_barney",
	"monster_barney_dead",
	"monster_bigmomma",
	"monster_blkop_osprey",
	"monster_blkop_apache",
	"monster_bloater",
	"monster_bodyguard",
	"monster_bullchicken",
	"monster_chumtoad",
	"monster_cleansuit_scientist",
	"monster_cockroach",
	"monster_flyer_flock",
	"monster_furniture",
	"monster_gargantua",
	"monster_generic",
	"monster_gman",
	"monster_gonome",
	"monster_grunt_ally_repel",
	"monster_grunt_repel",
	"monster_handgrenade",
	"monster_headcrab",
	"monster_hevsuit_dead",
	"monster_hgrunt_dead",
	"monster_houndeye",
	"monster_human_assassin",
	"monster_human_grunt",
	"monster_human_grunt_ally",
	"monster_human_grunt_ally_dead",
	"monster_human_medic_ally",
	"monster_human_torch_ally",
	"monster_hwgrunt",
	"monster_hwgrunt_repel",
	"monster_ichthyosaur",
	"monster_kingpin",
	"monster_leech",
	"monster_male_assassin",
	"monster_medic_ally_repel",
	"monster_miniturret",
	"monster_nihilanth",
	"monster_osprey",
	"monster_otis",
	"monster_otis_dead",
	"monster_pitdrone",
	"monster_rat",
	"monster_robogrunt",
	"monster_robogrunt_repel",
	"monster_satchel",
	"monster_scientist",
	"monster_scientist_dead",
	"monster_sentry",
	"monster_shockroach",
	"monster_shocktrooper",
	"monster_sitting_scientist",
	"monster_snark",
	"monster_sqknest",
	"monster_stukabat",
	"monster_tentacle",
	"monster_torch_ally_repel",
	"monster_tripmine",
	"monster_turret",
	"monster_zombie",
	"monster_zombie_barney",
	"monster_zombie_soldier"
};

new g_hRespawnEnt		= 0;
new g_hRelayEnt     	= 0;
new g_hGameOverEnt     	= 0;
new g_hRestartEnt     	= 0;
new g_hGameEndEnt     	= 0;

enum {
	SURVMODE_DISABLED = 0,
	SURVMODE_NORESPAWN,
	SURVMODE_WAVES
};

enum {
	TIMERMODE_NORMAL = 0,
	TIMERMODE_DAMAGE
};

enum {
	WAVEMODE_FIXED = 0,
	WAVEMODE_PERPLAYER,
	WAVEMODE_EXPONENTIAL,
};

//these are used when nextmapper is enabled
new g_cvarPluginSurvStartDelay;
new g_cvarAntiRushWaitStart;

// rest of stuff
new bool:g_bSurvivalEnabled = false;
new bool:g_bAllDead = false;
new bool:g_bDamagedRecently = false;
new bool:g_bWaveIncoming = false;
new bool:g_bInfoActivated = false;
new bool:g_bGameEnded = false;
new g_iPluginFlags;
new bool:g_bIsValidReviveBeacon[MAX_PLAYERS+1] = { false, ... };
new g_iRespawnTimeLeft = 0;
new g_szSpawnPointLastTargetName[MAX_NAME_LENGTH];

//native convars
new g_cvarNativeSurvMinPlayers;
new g_cvarNativeSurvMode;
new g_cvarNativeSurvRetries;
new g_cvarNativeSurvStartDelay;
new g_cvarNativeSurvStartOn;
new g_cvarNativeSurvSupported;
new g_cvarNativeSurvVoteAllow;

new g_cvarObserverMode;
new g_cvarObserverCyclic;

// convar variables
new bool:g_bPluginEnabled;
new g_iSurvivalMode;
new g_iSurvivalMinPlayers;
new Float:g_fSurvivalStartDelay;
new bool:g_bSurvivalActSpawn;
new g_iTimerMode;
new Float:g_fTimerAdvance;
new g_iWaveMode;
new g_iWaveMinTime;
new Float:g_fWaveTime;
new Float:g_fSpawnProtectTime;
new g_iSpawnProtectShellThick;
new bool:g_bReviveBeacons;

new Array:g_rgAvailableSpawnPoints;
new bool:g_bEmergencySpawning = false;

new bool:g_bHasCustomActivator = false;
new g_szCustomActivator[MAX_NAME_LENGTH] = "";

// safe position tracking, a small ring buffer per player
new Float:g_fSafePosHistory[MAX_PLAYERS+1][SAFEPOS_HISTORY_SIZE][3];
new Float:g_fSafePosTime[MAX_PLAYERS+1][SAFEPOS_HISTORY_SIZE];
new g_iSafePosHead[MAX_PLAYERS+1];	// next slot to write
new g_iSafePosCount[MAX_PLAYERS+1];	// how many slots hold valid data

// position picked from the history at the moment the player died
new Float:g_fDeathSafePos[MAX_PLAYERS+1][3];
new bool:g_bHasDeathSafePos[MAX_PLAYERS+1] = { false, ... };

// revive beacon entity per player
new g_hReviveBeacon[MAX_PLAYERS+1] = { 0, ... };
// where a player revived through their beacon must be moved to
new Float:g_fBeaconRevivePos[MAX_PLAYERS+1][3];
// set while a player is being revived through their beacon, so the medic teleport in HamForward_PlayerEndRevive_Post is skipped
new bool:g_bRevivingFromBeacon[MAX_PLAYERS+1] = { false, ... };
// state captured at death, used when deciding if a beacon is needed
new bool:g_bDiedGibbed[MAX_PLAYERS+1] = { false, ... };
new Float:g_fDeathOrigin[MAX_PLAYERS+1][3];

// triggers we never want a beacon in
new const g_szHazardTriggers[][] = {
	"trigger_hurt",
	"trigger_teleport"
};

/**
 * Initializes the plugin, registers commands and creates necessary ConVars.
 * Sets up all the configuration variables that control the plugin's behavior.
 *
 * @return void
 */
public plugin_precache()
{
	bind_pcvar_num(create_cvar("amx_survival_enabled", "1", FCVAR_NONE, "Enables the plugin"), g_bPluginEnabled);
	bind_pcvar_num(create_cvar("amx_survival_mode", "2", FCVAR_NONE, "Determines the mode of survival mode. 0 = Completely disable survival. 1 = Survival enabled, no respawns. 2 = Survival enabled, timer based."), g_iSurvivalMode);
	bind_pcvar_num(create_cvar("amx_survival_min_players", "2", FCVAR_NONE, "Mininum amount of players to enable survival mode. Lowest possible value is 1, to always enable survival mode."), g_iSurvivalMinPlayers);
	bind_pcvar_float(create_cvar("amx_survival_start_delay", "30", FCVAR_NONE, "How much time to wait before activating survival mode."), g_fSurvivalStartDelay);
	bind_pcvar_num(create_cvar("amx_survival_activation_spawn", "1", FCVAR_NONE, "Determines if the plugin should spawn players whenever a spawn point is activated. (Most of the time these represent checkpoints)"), g_bSurvivalActSpawn);
	bind_pcvar_num(create_cvar("amx_survival_timer_mode", "1", FCVAR_NONE, "Determines the behavior of the timer when the timer based survival is enabled. 0 = Fixed timer advance. 1 = Timer advances only when dealing damage"), g_iTimerMode);
	bind_pcvar_float(create_cvar("amx_survival_timer_advance", "10.0", FCVAR_NONE, "Determines how much time the timer should advance when dealing damage. Only works with 'amx_survival_timer_mode 2', no effect otherwise"), g_fTimerAdvance);
	bind_pcvar_num(create_cvar("amx_survival_wave_mode", "1", FCVAR_NONE, "If we are using the wave mode timer, how should the plugin calculate the time to respawn. 0 = Fixed defined time. 1 = Multiply 'amx_survival_wave_time' value per player. 2 = Exponential, using 'amx_survival_wave_time', for every player, add half. (starting from the second one)"), g_iWaveMode);
	bind_pcvar_num(create_cvar("amx_survival_wave_exponential_min_value", "1", FCVAR_NONE, "When using the exponential method, this determines what should be the minimum value to add to the wave time."), g_iWaveMinTime);
	bind_pcvar_float(create_cvar("amx_survival_wave_time", "25", FCVAR_NONE, "Time to wait before next spawn wave"), g_fWaveTime);
	bind_pcvar_float(create_cvar("amx_survival_sp", "2", FCVAR_NONE, "Determines spawn protection. How much time players should be protected. 0 to disable spawn protection"), g_fSpawnProtectTime);
	bind_pcvar_num(create_cvar("amx_survival_sp_shell_thick", "25", FCVAR_NONE, "If players are under the spawn protection effect, how thick should be the visible shield. 0 to disable shield."), g_iSpawnProtectShellThick);
	bind_pcvar_num(create_cvar("amx_survival_revive_beacons", "1", FCVAR_NONE, "Spawns a revive beacon for players whose body can't be reached (gibbed or fell somewhere out of sight), so medics can still revive them. 0 to disable."), g_bReviveBeacons);

	g_cvarNativeSurvMinPlayers = get_cvar_pointer("mp_survival_minplayers");
	g_cvarNativeSurvMode = get_cvar_pointer("mp_survival_mode");
	g_cvarNativeSurvRetries = get_cvar_pointer("mp_survival_retries");
	g_cvarNativeSurvStartDelay = get_cvar_pointer("mp_survival_startdelay");
	g_cvarNativeSurvStartOn = get_cvar_pointer("mp_survival_starton");
	g_cvarNativeSurvSupported = get_cvar_pointer("mp_survival_supported");
	g_cvarNativeSurvVoteAllow = get_cvar_pointer("mp_survival_voteallow");

	AutoExecConfig(true, "plugin-svencoop_altsurvival");
	//I need to forceread the configuration right now, because AutoExecConfigs executes too late
	new szConfigFolder[PLATFORM_MAX_PATH];
	get_configsdir(szConfigFolder, charsmax(szConfigFolder));
	server_cmd("exec %s/plugins/plugin-svencoop_altsurvival.cfg", szConfigFolder);
	server_exec();

	g_iPluginFlags = plugin_flags();

	precache_model(BEACON_MODEL);
	precache_sound(BEACON_SOUND);

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::plugin_precache() - Called", __BINARY__);

	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

	g_cvarObserverMode = get_cvar_pointer("mp_observer_mode");
	g_cvarObserverCyclic = get_cvar_pointer("mp_observer_cyclic");

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::plugin_precache() - Pointers Ready", __BINARY__);

	register_message(get_user_msgid("TextMsg"), "Message_TextMsg");

	register_dictionary("svencoop_altsurvival.txt");

	DisableNativeSurvival();
}

/**
 * If the native surivival mode is enabled, the respawner checkpoints do not work. 
 * This function makes that these checkpoints are usable, as they always exists regardless.
 *
 * @return void
 */
FixPointCheckpoints()
{
	if(g_iSurvivalMode == 0)
		return;

	new iEnt = 0;
	while ((iEnt = find_ent_by_class(iEnt, "point_checkpoint")))
	{
		set_pev(iEnt, pev_health, 1.0);

		static Float:fActivated = 0.0;
		pev(iEnt, pev_frags, fActivated);
		if(fActivated != 0.0)
			set_pev(iEnt, pev_effects, pev(iEnt, pev_effects) | EF_NODRAW);
		else 
			set_pev(iEnt, pev_effects, pev(iEnt, pev_effects) & ~EF_NODRAW);
	}
}

public plugin_end()
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
        server_print("[DEBUG] %s.amxx::plugin_end() - Called", __BINARY__);

	if(task_exists(TASKID_ENABLESURVIVAL))
		remove_task(TASKID_ENABLESURVIVAL);
	if(task_exists(TASKID_INITIALREINFORCEMENTS))
		remove_task(TASKID_INITIALREINFORCEMENTS);
	if(task_exists(TASKID_REINFORCEMENTCOOLDOWN))
		remove_task(TASKID_REINFORCEMENTCOOLDOWN);
	if(task_exists(TASKID_SPAWNPROTECT))
		remove_task(TASKID_SPAWNPROTECT);
	if(task_exists(TASKID_UNSTUCK))
		remove_task(TASKID_UNSTUCK);
	if(task_exists(TASKID_CLOCKFUNCTION))
		remove_task(TASKID_CLOCKFUNCTION);
	if(task_exists(TASKID_TRIGGERVOTEENTITY))
		remove_task(TASKID_TRIGGERVOTEENTITY);
	if(task_exists(TASKID_INFOACTIVATEDCOOLDOWN))
		remove_task(TASKID_INFOACTIVATEDCOOLDOWN);
	if(task_exists(TASKID_PLAYERSPAWN_POST_AFTER))
		remove_task(TASKID_PLAYERSPAWN_POST_AFTER);
	if(task_exists(TASKID_SAFEPOSITION))
		remove_task(TASKID_SAFEPOSITION);

	set_pcvar_bounds(g_cvarObserverCyclic, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarObserverCyclic, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarObserverMode, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarObserverMode, CvarBound_Lower, false, 0.0);
	set_pcvar_num(g_cvarObserverCyclic, 0);
	set_pcvar_num(g_cvarObserverMode, 0);

	if(g_rgAvailableSpawnPoints)
		ArrayDestroy(g_rgAvailableSpawnPoints);

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
        server_print("[DEBUG] %s.amxx::plugin_end() - Removed Tasks", __BINARY__);
}

public Message_TextMsg(iMsg, iType, iEntity)
{
	if(g_bPluginEnabled)
	{
		static szMsg[64]; 
		get_msg_arg_string(2, szMsg, charsmax(szMsg));
		if(containi(szMsg, NATIVE_SURV_STARTING_MSG) == 0)
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
				server_print("[DEBUG] %s::Message_TextMsg() - Server is sending native message", __BINARY__);

			return PLUGIN_HANDLED;
		}
	}

	return PLUGIN_CONTINUE;
}

public DisableNativeSurvival()
{
	set_pcvar_bounds(g_cvarNativeSurvMinPlayers, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvMinPlayers, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvMode, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvMode, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvRetries, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvRetries, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartDelay, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartDelay, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartOn, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartOn, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvSupported, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvSupported, CvarBound_Lower, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvVoteAllow, CvarBound_Upper, false, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvVoteAllow, CvarBound_Lower, false, 0.0);
	
	set_pcvar_bounds(g_cvarNativeSurvMinPlayers, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvMinPlayers, CvarBound_Lower, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvMode, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvMode, CvarBound_Lower, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvRetries, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvRetries, CvarBound_Lower, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartDelay, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartDelay, CvarBound_Lower, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartOn, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvStartOn, CvarBound_Lower, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvSupported, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvSupported, CvarBound_Lower, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvVoteAllow, CvarBound_Upper, true, 0.0);
	set_pcvar_bounds(g_cvarNativeSurvVoteAllow, CvarBound_Lower, true, 0.0);

	new hAsSurvEnabled = get_cvar_pointer("survival_enabled");
	if(hAsSurvEnabled)
	{	
		set_pcvar_num(hAsSurvEnabled, 0);
		set_pcvar_bounds(hAsSurvEnabled, CvarBound_Upper, true, 0.0);
		set_pcvar_bounds(hAsSurvEnabled, CvarBound_Lower, true, 0.0);
	}

	new hAsSurvStartOn = get_cvar_pointer("survival_start_on");
	if(hAsSurvStartOn)
	{
		set_pcvar_num(hAsSurvStartOn, 0);
		set_pcvar_bounds(hAsSurvStartOn, CvarBound_Upper, true, 0.0);
		set_pcvar_bounds(hAsSurvStartOn, CvarBound_Lower, true, 0.0);
	}
}

/**
 * Called after all configuration files have been executed.
 * Initializes plugin variables, sets up hooks, and creates necessary entities.
 * Also handles compatibility with the Nextmapper plugin.
 *
 * @return void
 */
public plugin_cfg()
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::plugin_cfg() - Called", __BINARY__);

	new bool:bSvenCoopNextmapperRunning = get_cvar_pointer("amx_sven_nextmapper_enabled") > 0;

	if(bSvenCoopNextmapperRunning)
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::plugin_cfg() - Sven Co-op Nextmapper Running", __BINARY__);

		g_cvarPluginSurvStartDelay = get_cvar_pointer("amx_survival_start_delay");
		g_cvarAntiRushWaitStart = get_cvar_pointer("amx_sven_antirush_wait_start");
		new Float:fThisDelay = get_pcvar_float(g_cvarPluginSurvStartDelay);
		new Float:fNmDelay = get_pcvar_float(g_cvarAntiRushWaitStart);

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::plugin_cfg() - fThisDelay is %f, fNmDelay is %f", __BINARY__, fThisDelay, fNmDelay);

		if(fThisDelay <= fNmDelay)
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
				server_print("[DEBUG] %s::plugin_cfg() - Native delay less than nextmapper delay, adjusting", __BINARY__);

			g_fSurvivalStartDelay = (fNmDelay + 2.0);
		}
	}

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::plugin_cfg() - Hooking Events", __BINARY__);

	register_concmd("amx_respawn", "ConsoleCommand_RespawnDeadPlayers", ADMIN_BAN, "Respawns All Players"); 
	register_concmd("amx_survival_activate_now", "ConsoleCommand_SurvivalActivateNow", ADMIN_BAN, "Tries to activate survival mode"); 

	RegisterHam(Ham_Killed, "player", "HamForward_PlayerKilled_Post", true);
	RegisterHam(Ham_SC_EndRevive, "player", "HamForward_PlayerEndRevive_Post", true);
	RegisterHam(Ham_SC_Player_SpecialSpawn, "player", "HamForward_PlayerEndRevive_Post", true);
	RegisterHam(Ham_Spawn, "player", "HamForward_PlayerSpawn_Pre");
	RegisterHam(Ham_Spawn, "player", "HamForward_PlayerSpawn_Post", true);

	RegisterHam(Ham_Use, "game_end", "HamForward_UseGameEnd_Pre", false);

	RegisterHam(Ham_Use, "info_player_deathmatch", "HamForward_UseInfoPlayerSpawn_Pre", false); // deathmatch implies dm2 as well
	RegisterHam(Ham_Use, "info_player_coop", "HamForward_UseInfoPlayerSpawn_Pre", false); // coop implies start as well
	RegisterHam(Ham_Use, "info_player_deathmatch", "HamForward_UseInfoPlayerSpawn_Post", true); // ditto
	RegisterHam(Ham_Use, "info_player_coop", "HamForward_UseInfoPlayerSpawn_Post", true); // ditto

	RegisterHam(Ham_Use, "trigger_respawn", "HamForward_UseInfoPlayerSpawn_Post", true);  
	
	RegisterHam(Ham_Weapon_SecondaryAttack, "weapon_medkit", "HamForward_MedkitSecondaryAttack_Pre", false);
	RegisterHam(Ham_Weapon_RetireWeapon, "weapon_medkit", "HamForward_MedkitRetireWeapon_Post", true);

	// revive beacons are info_targets, these hooks ignore every info_target that isn't a beacon
	RegisterHam(Ham_SC_IsRevivable, BEACON_CLASSNAME, "HamForward_BeaconIsRevivable_Pre", false);
	RegisterHam(Ham_SC_EndRevive, BEACON_CLASSNAME, "HamForward_BeaconEndRevive_Pre", false);
	RegisterHam(Ham_Think, BEACON_CLASSNAME, "HamForward_BeaconThink_Pre", false);

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::plugin_cfg() - Done Hooking Events", __BINARY__);
	
	//add custom 
	g_bAllDead = false;
	g_bWaveIncoming = false;
	g_bInfoActivated = false;
	
	RegisterMonsterHooks();

	set_task(1.0, "Task_ClockFunction", TASKID_CLOCKFUNCTION, _, _, "b");
	set_task(SAFEPOS_SAMPLE_INTERVAL, "Task_SampleSafePositions", TASKID_SAFEPOSITION, _, _, "b");

	SetupNeededEnts();
	MapSpecificFixes();
	LoadCustomActivator();
	ImSureThereAreSpawns();
}

public OnConfigsExecuted()
{
	register_cvar("amx_survival_version", PLUGIN_VERSION, FCVAR_SERVER);
}

LoadCustomActivator()
{
	new szMap[MAX_NAME_LENGTH];
	get_mapname(szMap, charsmax(szMap));
	new szDataDir[PLATFORM_MAX_PATH];
	get_datadir(szDataDir, charsmax(szDataDir));
	new szActivatorFilePath[PLATFORM_MAX_PATH];
	new szDesiredDir[PLATFORM_MAX_PATH];
	formatex(szDesiredDir, charsmax(szDesiredDir), "%s/survival_activators", szDataDir);
	mkdir(szDesiredDir, _, true);
	formatex(szActivatorFilePath, charsmax(szActivatorFilePath), "%s/survival_activators/%s.txt", szDataDir, szMap);
	if(file_exists(szActivatorFilePath))
	{
		new hFile = fopen(szActivatorFilePath, "r");
		if(hFile)
		{
			new szActivatorName[MAX_NAME_LENGTH];
			fgets(hFile, szActivatorName, charsmax(szActivatorName));
			fclose(hFile);

			if(strlen(szActivatorName) > 0)
			{
				g_bHasCustomActivator = true;
				copy(g_szCustomActivator, charsmax(g_szCustomActivator), szActivatorName);
				new iEnt = 0;
				while((iEnt = find_ent_by_tname(iEnt, g_szCustomActivator)))
				{
					RegisterHamFromEntity(Ham_Use, iEnt, "HamForward_ActivatorUse_Post", true);
				}
			}
		}
	}
}

public HamForward_ActivatorUse_Post(iEnt)
{
	if(g_bSurvivalEnabled)
		return HAM_IGNORED;

	new szThisTargetName[MAX_NAME_LENGTH];
	pev(iEnt, pev_targetname, szThisTargetName, charsmax(szThisTargetName));
	if(g_bHasCustomActivator && iEnt > 0 && equali(szThisTargetName, g_szCustomActivator))
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::HamForward_ActivatorUse_Post() - Custom Activator %s used", __BINARY__, g_szCustomActivator);

		EnableSurvival();
	}

	return HAM_IGNORED;
}

MapSpecificFixes()
{
	new szMap[MAX_NAME_LENGTH];
	get_mapname(szMap, charsmax(szMap));
	if(equali(szMap, "sc_robination_revised"))
	{
		// apparently, survival mode wasn't enough for the mapper, there's another game over trigger that
		// activates if all players are dead, even if survival mode is disabled
		new iEnt = 0;
		iEnt = find_ent_by_tname(0, "checknoobs"); //yes, the entity's targetname is called like this
		if(iEnt)
			remove_entity(iEnt);

		// this should be the only stepping stone, well, until the map gets updated to completely break 
		// the plugin's logic but, surely it won't happen, right? :clueless:
	}
}

ImSureThereAreSpawns()
{
	// ok, this is how it works, I'm gonna scan all possible spawn points for AVAILABLE spawn points
	// meaning spawns players can use
	g_rgAvailableSpawnPoints = ArrayCreate();

	//info_player_start
	//info_player_deathmatch
	//info_player_coop
	//info_player_dm2

	new iEnt = 0;
	while((iEnt = find_ent_by_class(iEnt, "info_player_start")))
	{
		if(pev_valid(iEnt) && !(pev(iEnt, pev_spawnflags) & SF_SPAWN_START_OFF))
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
			{
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - Adding %d to possible spawn points.", __BINARY__, iEnt);
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - pev(iEnt, pev_spawnflags) %d", __BINARY__, pev(iEnt, pev_spawnflags));
			}
			ArrayPushCell(g_rgAvailableSpawnPoints, iEnt);
		}
	}

	iEnt = 0;
	while((iEnt = find_ent_by_class(iEnt, "info_player_deathmatch")))
	{
		if(pev_valid(iEnt) && !(pev(iEnt, pev_spawnflags) & SF_SPAWN_START_OFF))
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
			{
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - Adding %d to possible spawn points.", __BINARY__, iEnt);
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - pev(iEnt, pev_spawnflags) %d", __BINARY__, pev(iEnt, pev_spawnflags));
			}
			ArrayPushCell(g_rgAvailableSpawnPoints, iEnt);
		}
	}

	iEnt = 0;
	while((iEnt = find_ent_by_class(iEnt, "info_player_dm2")))
	{
		if(pev_valid(iEnt) && !(pev(iEnt, pev_spawnflags) & SF_SPAWN_START_OFF))
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
			{
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - Adding %d to possible spawn points.", __BINARY__, iEnt);
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - pev(iEnt, pev_spawnflags) %d", __BINARY__, pev(iEnt, pev_spawnflags));
			}
			ArrayPushCell(g_rgAvailableSpawnPoints, iEnt);
		}
	}

	iEnt = 0;
	while((iEnt = find_ent_by_class(iEnt, "info_player_coop")))
	{
		if(pev_valid(iEnt) && !(pev(iEnt, pev_spawnflags) & SF_SPAWN_START_OFF))
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
			{
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - Adding %d to possible spawn points.", __BINARY__, iEnt);
				server_print("[DEBUG] %s::ImSureThereAreSpawns() - pev(iEnt, pev_spawnflags) %d", __BINARY__, pev(iEnt, pev_spawnflags));
			}
			ArrayPushCell(g_rgAvailableSpawnPoints, iEnt);
		}
	}

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::ImSureThereAreSpawns() - We have %d possible spawn points.", __BINARY__, ArraySize(g_rgAvailableSpawnPoints));
}

/**
 * Creates and configures necessary game entities for plugin functionality.
 * Sets up respawn triggers, relay entities, and vote handling entities.
 *
 * @return void
 */
public SetupNeededEnts()
{
	g_hRespawnEnt = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, RESPAWN_CLASSNAME));
	g_hRelayEnt = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, RELAY_CLASSNAME));
	g_hGameOverEnt = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, GAMEOVER_VOTE_CLASSNAME));
	g_hRestartEnt = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, RESTART_CLASSNAME));
	g_hGameEndEnt = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, GAMEEND_CLASSNAME));

	if(!g_hRespawnEnt || !g_hRelayEnt || !g_hGameOverEnt || !g_hRestartEnt || !g_hGameEndEnt || !pev_valid(g_hRespawnEnt) || !pev_valid(g_hRelayEnt) || !pev_valid(g_hGameOverEnt) || !pev_valid(g_hRestartEnt) || !pev_valid(g_hGameEndEnt))
    {
        server_print("[CRITICAL] %s::SetupNeededEnts() - Failed to create needed ents. Stopping.", __BINARY__);
        set_fail_state("Failed to create needed ents");
    }

	set_pev(g_hRespawnEnt, pev_targetname, RESPAWN_TARGETNAME);
	set_pev(g_hRespawnEnt, pev_spawnflags, SF_RESPAWN_DEADONLY | SF_RESPAWN_DONTMOVE);
	set_pev(g_hRespawnEnt, pev_flags, pev(g_hRespawnEnt, pev_flags) | FL_CUSTOMENTITY);
	dllfunc(DLLFunc_Spawn, g_hRespawnEnt);

	
	set_pev(g_hRelayEnt, pev_targetname, RELAY_TARGETNAME);
	set_pev(g_hRelayEnt, pev_flags, pev(g_hRelayEnt, pev_flags) | FL_CUSTOMENTITY);
	dllfunc(DLLFunc_Spawn, g_hRelayEnt);

	set_pev(g_hGameOverEnt, pev_message, "Game Over^nRestart map?");
	set_pev(g_hGameOverEnt, pev_frags, 20.0); //20 seconds to vote
	set_pev(g_hGameOverEnt, pev_health, 60.0); //60% needed to continue
	set_pev(g_hGameOverEnt, pev_target, RESTART_TARGETNAME);
	set_pev(g_hGameOverEnt, pev_netname, GAMEEND_TARGETNAME);
	set_pev(g_hGameOverEnt, pev_noise, GAMEEND_TARGETNAME);
	set_pev(g_hGameOverEnt, pev_targetname, GAMEOVER_VOTE_TARGETNAME);
	set_pev(g_hGameOverEnt, pev_flags, pev(g_hGameOverEnt, pev_flags) | FL_CUSTOMENTITY);
	dllfunc(DLLFunc_Spawn, g_hGameOverEnt);

	
	set_pev(g_hRestartEnt, pev_targetname, RESTART_TARGETNAME);
	set_pev(g_hRestartEnt, pev_flags, pev(g_hRestartEnt, pev_flags) | FL_CUSTOMENTITY);
	RegisterHam(Ham_Use, RESTART_CLASSNAME, "Event_RestartVoteOption_Use", true);
	dllfunc(DLLFunc_Spawn, g_hRestartEnt);

	
	set_pev(g_hGameEndEnt, pev_targetname, GAMEEND_TARGETNAME);
	set_pev(g_hGameEndEnt, pev_flags, pev(g_hGameEndEnt, pev_flags) | FL_CUSTOMENTITY);
	dllfunc(DLLFunc_Spawn, g_hGameEndEnt);
}

/**
 * Handler for restart vote entity usage.
 * Executes map restart when triggered.
 *
 * @param iEnt Entity index of the vote trigger
 *
 * @return HAM_IGNORED Continue normal execution
 */
public Event_RestartVoteOption_Use(iEnt)
{
	if(iEnt == g_hRestartEnt)
		server_cmd("restart");

	return HAM_IGNORED;
}

/**
 * Handles player disconnection events.
 *
 * Updates player counts and survival mode state.
 *
 * @param iClient Index of disconnecting client
 *
 * @return void
 */
public client_disconnected(iClient)
{
	ResetSafePositions(iClient);

	if(!g_bPluginEnabled)
		return;

	if(g_iSurvivalMode == SURVMODE_DISABLED)
		return;

	RequestFrame("FrameNext_ClientDisconnected_After", TASKID_CLIENTDISCONNECTED_AFTER+iClient);
}

public FrameNext_ClientDisconnected_After(iTaskId)
{
	new iClient = iTaskId - TASKID_CLIENTDISCONNECTED_AFTER;

	//we don't do anything important, we can pass it without validation
	HandleLossOfPlayer(iClient);
}

public HamForward_UseGameEnd_Pre()
{
	g_bGameEnded = true;
}

/**
 * Handles preparation for player revival with medkit.
 * Marks the reviving player as being a valid revival beacon.
 *
 * @param iWeaponId Index of the medkit weapon entity
 *
 * @return void
 */
public HamForward_MedkitSecondaryAttack_Pre(iWeapon)
{
	if(!g_bPluginEnabled)
		return;
	
	new iClient = get_ent_data_entity(iWeapon, "CBasePlayerItem", "m_hPlayer");
	g_bIsValidReviveBeacon[iClient] = true;
}

/**
 * Post-hook for medkit retirement (switching weapons).
 * Clears revival beacon status.
 *
 * @param iWeapon Index of the medkit weapon entity
 *
 * @return void
 */
public HamForward_MedkitRetireWeapon_Post(iWeapon)
{
	if(!g_bPluginEnabled)
		return;

	new iClient = get_ent_data_entity(iWeapon, "CBasePlayerItem", "m_hPlayer");
	g_bIsValidReviveBeacon[iClient] = false;
}

/**
 * Handles new player connections.
 * Checks and updates reinforcement conditions.
 *
 * @param iClient Index of connecting client
 *
 * @return void
 */
public client_putinserver(iClient)
{
	ResetSafePositions(iClient);

	if(!g_bPluginEnabled)
		return;
		
	if(g_iSurvivalMode != SURVMODE_DISABLED && g_bSurvivalEnabled)
		CheckReinforcementConditions();
}

/**
 * Evaluates if reinforcement wave should be triggered.
 * Initiates wave timer if conditions are met.
 *
 * @return void
 */
CheckReinforcementConditions()
{
	new iAlivePlayers = get_playersnum_ex(GetPlayers_ExcludeDead);
	new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);
	
	if(iAlivePlayers > 0 && g_bPluginEnabled)
	{
		if(g_iSurvivalMode == SURVMODE_WAVES && !g_bWaveIncoming && iDeadPlayers > 0)
		{
			if(!task_exists(TASKID_INITIALREINFORCEMENTS) || !g_bAllDead)
			{
				switch(g_iWaveMode)
				{
					case WAVEMODE_FIXED:
					{
						g_iRespawnTimeLeft = floatround(g_fWaveTime);
					}
					case WAVEMODE_PERPLAYER:
					{
						g_iRespawnTimeLeft = floatround(g_fWaveTime*(iAlivePlayers+iDeadPlayers));
					}
					case WAVEMODE_EXPONENTIAL:
					{
						new iPlayerCount = iAlivePlayers+iDeadPlayers;
						new Float:fBaseTime = g_fWaveTime; 

						g_iRespawnTimeLeft = 0;
						for(new x = 1; x <= iPlayerCount; x++)
						{
							g_iRespawnTimeLeft += floatround(fBaseTime);

							fBaseTime /= 2; 

							if(fBaseTime < g_iWaveMinTime)
								fBaseTime = g_iWaveMinTime*1.0; //prevents tag mismatch
						}
					}
				}
				g_bWaveIncoming = true;
				set_task(10.0, "CallForReinforcements", TASKID_INITIALREINFORCEMENTS);
			}
		}
	}
}

/**
 * Post-hook for player death events.
 * Handles game over conditions and reinforcement scheduling.
 *
 * @param iClient Index of killed player
 *
 * @return HAM_IGNORED Continue normal execution
 */
public HamForward_PlayerKilled_Post(iClient, iAttacker, iShouldGib)
{
	if(!g_bPluginEnabled)
		return;

	StoreDeathSafePosition(iClient);
	ScheduleReviveBeacon(iClient, iShouldGib);

	if(g_iSurvivalMode == SURVMODE_DISABLED)
		return;
		
	HandleLossOfPlayer(iClient);
}

HandleLossOfPlayer(iClient)
{
	if(!g_bPluginEnabled)
		return;

	if(g_iSurvivalMode == SURVMODE_DISABLED)
		return;

	if(g_bAllDead)
		return;

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
	{
		if(is_user_connected(iClient))
			server_print("[DEBUG] %s::HamForward_PlayerKilled_Post() - Called on %N", __BINARY__, iClient);
		else
			server_print("[DEBUG] %s::HamForward_PlayerKilled_Post() - Called on Player %d (Disconnected)", __BINARY__, iClient);
	}

	g_bIsValidReviveBeacon[iClient] = false;
	
	if(g_bSurvivalEnabled && !g_bGameEnded)
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::HamForward_PlayerKilled_Post() - Survival is enabled", __BINARY__);

		new iAlivePlayers = get_playersnum_ex(GetPlayers_ExcludeDead);

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::HamForward_PlayerKilled_Post() - iAlivePlayers is %d", __BINARY__, iAlivePlayers);

		if(iAlivePlayers == 0)
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
				server_print("[DEBUG] %s::HamForward_PlayerKilled_Post() - No more living players, ending game.", __BINARY__);

			client_print(0, print_chat, "%L", LANG_PLAYER, random(100) <= 80 ? "SVENALTSRV_GAME_OVER" : "SVENALTSRV_GAME_OVER_SASSY");
			g_bAllDead = true;
			set_task(5.0, "TriggerVoteEntity", TASKID_TRIGGERVOTEENTITY);
		}
		else 
			CheckReinforcementConditions();
	}
}

/**
 * Triggers the game over vote entity.
 * Called when all players are dead.
 *
 * @return void
 */
public TriggerVoteEntity()
{
	ExecuteHamB(Ham_Use, g_hGameOverEnt, g_hGameOverEnt, g_hGameOverEnt, 1, 1.0);
}

/**
 * Post-hook for monster damage events.
 * 
 * Updates timer advancement based on combat activity. Once this happens we need to
 * tell the plugin the players are actually advancing the map, so the respawn clock
 * might advance. (This is to prevent players waiting for reinforcements in a safe place
 * causing an stale standard gameplay with long respawn times)
 *
 * @param iMonster Index of damaged monster entity
 * @param fDamage Amount of damage dealt
 *
 * @return void
 */
public Event_GetDamagePoints_Post(iMonster, iAttacker, iInflictor, Float:fDamage)
{
	if(iAttacker >= 1 && iAttacker <= MaxClients && fDamage > 1.0)
	{
		g_bDamagedRecently = true;
		
		if(!task_exists(TASKID_REINFORCEMENTCOOLDOWN))
			set_task(g_fTimerAdvance, "Task_ReinforcementCooldown", TASKID_REINFORCEMENTCOOLDOWN);
		else
		{
			remove_task(TASKID_REINFORCEMENTCOOLDOWN);
			set_task(g_fTimerAdvance, "Task_ReinforcementCooldown", TASKID_REINFORCEMENTCOOLDOWN);
		}
	}
}

 /**
 * Pre-hook for spawn point activation. Check if the ent is not in the available spawn points
 * if it is, it means the spawn point is no longer available
 *
 * @return void
 */
public HamForward_UseInfoPlayerSpawn_Pre(iSpawnPoint)
{
	new szTargetName[MAX_NAME_LENGTH], szClassName[MAX_NAME_LENGTH];

	if(!pev_valid(iSpawnPoint))
		return HAM_IGNORED;

	pev(iSpawnPoint, pev_targetname, szTargetName, charsmax(szTargetName));
	pev(iSpawnPoint, pev_classname, szClassName, charsmax(szClassName));

	if(equali("info_target", szClassName)) //unsure why is it called on this
		return HAM_IGNORED;

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
	{
		server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Pre() - Called on %d (%s)", __BINARY__, iSpawnPoint, szTargetName);
		server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Pre() - We have %d possible spawn points.", __BINARY__, ArraySize(g_rgAvailableSpawnPoints));
	}

	new iSpawnPointIndex = ArrayFindValue(g_rgAvailableSpawnPoints, iSpawnPoint);

	if(iSpawnPointIndex == -1)
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Pre() - %d didn't exist in the spawns, adding it. (it was activated)", __BINARY__, iSpawnPoint);
		ArrayPushCell(g_rgAvailableSpawnPoints, iSpawnPoint);
	}
	else 
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Pre() - %d existed in spawns, removing it. (it was deactivated)", __BINARY__, iSpawnPoint);
		ArrayDeleteItem(g_rgAvailableSpawnPoints, iSpawnPointIndex);
	}

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Pre() - We have %d possible spawn points.", __BINARY__, ArraySize(g_rgAvailableSpawnPoints));

	if(ArraySize(g_rgAvailableSpawnPoints) == 0)
	{
		//no more spawns
		//saving last activation to create emergency spawns

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Pre() - No more spawns, activating emergency spawns.", __BINARY__);
			
		pev(iSpawnPoint, pev_targetname, g_szSpawnPointLastTargetName, charsmax(g_szSpawnPointLastTargetName));

		new iEnt = 0;
		while((iEnt = find_ent_by_tname(iEnt, g_szSpawnPointLastTargetName)))
		{
			if(pev_valid(iEnt))
			{
				new szClassName[MAX_NAME_LENGTH];
				pev(iEnt, pev_classname, szClassName, charsmax(szClassName));
				new Float:fOrigin[3];
				pev(iEnt, pev_origin, fOrigin);
				new iEmSpawn = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, szClassName));
				set_pev(iEmSpawn, pev_origin, fOrigin);
				set_pev(iEmSpawn, pev_targetname, EMERGENCY_SPAWN_TARGETNAME);
				dllfunc(DLLFunc_Spawn, iEmSpawn);
			}
		}

		g_bEmergencySpawning = true;
	}
	else if(g_bEmergencySpawning)
	{
		new iEnt = 0;
		//there are spawns now, and we were using emergency spawning
		while((iEnt = find_ent_by_tname(iEnt, EMERGENCY_SPAWN_TARGETNAME)))
			remove_entity(iEnt);

		g_bEmergencySpawning = false;
	}

	return HAM_IGNORED;
}

 /**
 * Post-hook for spawn point activation. It sets up a boolean to 
 * prevent players from spawning multiple times in the next frame due to multiple
 * spawn entities being activated due to having the same targetname
 *
 * @return void
 */
public HamForward_UseInfoPlayerSpawn_Post()
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HamForward_UseInfoPlayerSpawn_Post() - Called", __BINARY__);

	if(!g_bInfoActivated && g_bPluginEnabled && g_iSurvivalMode != SURVMODE_DISABLED && g_bSurvivalEnabled && g_bSurvivalActSpawn && !g_bAllDead)
	{
		g_bInfoActivated = true;
		RespawnAllPlayers();
		set_task(1.0, "Task_InfoActivatedCooldown", TASKID_INFOACTIVATEDCOOLDOWN);
	}
}

/**
 * Timer task to reset spawn point activation status.
 * Prevents multiple spawns from single activation.
 *
 * @return void
 */
public Task_InfoActivatedCooldown()
{
	g_bInfoActivated = false;
}

/**
 * Recurring timer task that manages reinforcement wave countdown.
 * Updates HUD messages and triggers reinforcements.
 *
 * @return void
 */
public Task_ClockFunction()
{
	if(!g_bPluginEnabled || !g_bSurvivalEnabled || g_iSurvivalMode != SURVMODE_WAVES || !g_bWaveIncoming || task_exists(TASKID_INITIALREINFORCEMENTS) || g_bAllDead)
        return;

	new iAlivePlayers = get_playersnum_ex(GetPlayers_ExcludeDead);
	new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);

	if(iDeadPlayers == 0 || iAlivePlayers == 0)
	{
		g_bWaveIncoming = false;
		return;
	}
	
	if(g_iTimerMode == TIMERMODE_DAMAGE && !g_bDamagedRecently)
		set_hudmessage(255,0,0,0.5,0.8,0,1.0,2.0,0.0,0.0,10);
	else 
	{
		set_hudmessage(50,135,180,0.5,0.8,0,1.0,2.0,0.0,0.0,10);
		g_iRespawnTimeLeft--;
	}

	show_hudmessage(0, "%L", LANG_PLAYER, "SVENALTSRV_REINFORCEMENTS_HUD", g_iRespawnTimeLeft);
	
	if(g_iRespawnTimeLeft == 0)
		ReinforcementsArrived();
}

/**
 * Timer task to reset recent damage status.
 * Controls timer advancement in damage-based mode.
 *
 * @return void
 */
public Task_ReinforcementCooldown()
{
	g_bDamagedRecently = false;
}

/**
 * Initiates reinforcement wave countdown.
 * Displays countdown message to players.
 *
 * @return void
 */
public CallForReinforcements()
{
	if(!g_bPluginEnabled || g_iSurvivalMode == SURVMODE_DISABLED || !g_bSurvivalEnabled || g_bAllDead)
        return;

	new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);

	if(iDeadPlayers >= 1)
		client_print(0, print_chat, "%L", LANG_PLAYER, "SVENALTSRV_REINFORCEMENTS_ANN", g_iRespawnTimeLeft);
	else
		g_bWaveIncoming = false;
}

/**
 * Handles arrival of reinforcement wave.
 * Respawns dead players and resets wave status.
 *
 * @return void
 */
public ReinforcementsArrived()
{
	if(!g_bPluginEnabled || g_iSurvivalMode == SURVMODE_DISABLED || !g_bSurvivalEnabled || g_bAllDead)
        return;

	if(!g_bAllDead && g_bWaveIncoming)
	{
		new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);

		if(iDeadPlayers > 0)
		{
			client_print(0, print_chat, "%L", LANG_PLAYER, "SVENALTSRV_REINFORCEMENTS_ARR");
			RespawnAllPlayers();
		}
		g_bWaveIncoming = false;
	}
}

public HamForward_PlayerSpawn_Pre(iClient)
{
	if(!g_bPluginEnabled || g_iSurvivalMode == SURVMODE_DISABLED || !g_bSurvivalEnabled)
        return HAM_IGNORED;

	if(g_bAllDead)
		return HAM_SUPERCEDE; //prevent spawns if players are dead.
	
	//this seems unsafe, we should probably abort the vote somehow and let them spawn to continue playing?
	
	return HAM_IGNORED;
}

/**
 * Post-hook for player spawn events.
 * Handles survival mode activation and spawn protection.
 *
 * @param iClient Index of spawned player
 *
 * @return HAM_IGNORED Continue normal execution
 */
public HamForward_PlayerSpawn_Post(iClient)
{
	// fresh life, old samples belong to an area the player may never return to.
	// the death position is kept, in case this is also called when entering observer mode
	if(IsValidUserIndex(iClient))
		ResetSafePositions(iClient, false);

	if(!g_bPluginEnabled || g_iSurvivalMode == SURVMODE_DISABLED || !iClient || !is_user_connected(iClient))
		return HAM_IGNORED;

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HamForward_PlayerSpawn_Post() - Called on %N", __BINARY__,  iClient);

	//first spawn always considers player as dead (even in a post hook!), also functions like playercounts will return 0
	//so, for safety we will execute our logic in a little while after
	RequestFrame("FrameNext_PlayerSpawn_Post_After", TASKID_PLAYERSPAWN_POST_AFTER+get_user_userid(iClient));

	return HAM_IGNORED;
}

public FrameNext_PlayerSpawn_Post_After(iTaskId)
{
	new iUserId = iTaskId - TASKID_PLAYERSPAWN_POST_AFTER;

	if(!iUserId)
		return;

	new iClient = find_player_ex(FindPlayer_MatchUserId, iUserId);

	if(!iClient || !is_user_connected(iClient) || !is_user_alive(iClient))
		return; 

	SurvivalActivateNow();

	if(g_fSpawnProtectTime > 0.0) 
		SpawnProtectEnable(iClient);
}

/**
 * Enables temporary invulnerability for newly spawned players.
 * Applies visual effects and sets up protection removal timer.
 *
 * @param iClient Index of player to protect
 *
 * @return void
 */
public SpawnProtectEnable(iClient)
{
	if(is_user_connected(iClient) && is_user_alive(iClient))
	{
		set_user_godmode(iClient, 1);
		set_user_rendering(iClient, kRenderFxGlowShell, 255, 255, 255, kRenderNormal, g_iSpawnProtectShellThick);
		set_task(g_fSpawnProtectTime, "Task_SpawnProtectDisable", TASKID_SPAWNPROTECT+iClient);
	}
}

SurvivalActivateNow()
{
	if(g_iSurvivalMode != SURVMODE_DISABLED)
	{
		new iPlayersNum = get_playersnum_ex();

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
		{
			server_print("[DEBUG] %s::SurvivalActivateNow() - g_iSurvivalMode is %d", __BINARY__, g_iSurvivalMode);
			server_print("[DEBUG] %s::SurvivalActivateNow() - g_iSurvivalMinPlayers is %d", __BINARY__, g_iSurvivalMinPlayers);
			server_print("[DEBUG] %s::SurvivalActivateNow() - iPlayersNum is %d", __BINARY__, iPlayersNum);
			server_print("[DEBUG] %s::SurvivalActivateNow() - g_bSurvivalEnabled is %b", __BINARY__, g_bSurvivalEnabled);
		}

		if(g_bHasCustomActivator)
			return;

		if(!g_bSurvivalEnabled && iPlayersNum >= g_iSurvivalMinPlayers)
		{
			if(!task_exists(TASKID_ENABLESURVIVAL))
			{
				if(g_iPluginFlags & AMX_FLAG_DEBUG)
					server_print("[DEBUG] %s::SurvivalActivateNow() - I want to enable survival mode", __BINARY__);
					
				new iEnableSurvivalTime = floatround(g_fSurvivalStartDelay);
				client_print(0, print_chat, "%L", LANG_PLAYER, "SVENALTSRV_SURV_ENABLING", iEnableSurvivalTime);
				server_print("%L", LANG_SERVER, "SVENALTSRV_SURV_ENABLING", iEnableSurvivalTime);
				client_print(0, print_center, "%L", LANG_PLAYER, "SVENALTSRV_SURV_ENABLING", iEnableSurvivalTime);
				set_task(g_fSurvivalStartDelay, "Task_EnableSurvival", TASKID_ENABLESURVIVAL);
			}
		}
		else if(!g_bSurvivalEnabled)
		{
			client_print(0, print_chat, "%L", LANG_PLAYER, "SVENALTSRV_SURV_CANT", g_iSurvivalMinPlayers);

			if(task_exists(TASKID_ENABLESURVIVAL))
				remove_task(TASKID_ENABLESURVIVAL);
		}
	}
}

/**
 * Enables survival mode.
 * Sets up necessary game settings and notifies players.
 *
 * @return void
 */
public Task_EnableSurvival()
{
	new iPlayersNum = get_playersnum_ex();

	if(iPlayersNum > 0)
		EnableSurvival();
}

EnableSurvival()
{
	RespawnAllPlayers();
	client_print(0, print_chat, "%L", LANG_PLAYER, "SVENALTSRV_SURV_ENABLED");
	client_print(0, print_center, "%L", LANG_PLAYER, "SVENALTSRV_SURV_ENABLED_CENTER");
	set_pcvar_bounds(g_cvarObserverCyclic, CvarBound_Upper, true, 1.0);
	set_pcvar_bounds(g_cvarObserverCyclic, CvarBound_Lower, true, 1.0);
	set_pcvar_bounds(g_cvarObserverMode, CvarBound_Upper, true, 1.0);
	set_pcvar_bounds(g_cvarObserverMode, CvarBound_Lower, true, 1.0);
	set_pcvar_bool(g_cvarObserverMode, true);
	set_pcvar_bool(g_cvarObserverCyclic, true);
	g_bSurvivalEnabled = true;
	FixPointCheckpoints();
}

/**
 * Timer task to remove spawn protection.
 * Removes godmode and visual effects.
 *
 * @param iTaskId Task ID containing client index
 *
 * @return void
 */
public Task_SpawnProtectDisable(iTaskId) 
{
	new iClient = iTaskId-TASKID_SPAWNPROTECT;
	if(!is_user_connected(iClient))
		return;
	else
	{
		set_user_godmode(iClient, 0);
		set_user_rendering(iClient, kRenderFxNone, 0, 0, 0, kRenderNormal, 0);
	}
}

/**
 * Post-hook for player revival events. Handles revival location adjustment and spawn protection.
 *
 * The function will attempt to teleport revived players to a safe location in case they fell
 * into a dangerous place like lava or a laser
 *
 * @param iClient Index of revived player
 *
 * @return HAM_IGNORED Continue normal execution
 */
public HamForward_PlayerEndRevive_Post(iClient)
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HamForward_PlayerEndRevive_Post() - Called on client %d", __BINARY__, iClient);

	// read before ResetSafePositions clears it
	new bool:bFromBeacon = IsValidUserIndex(iClient) && g_bRevivingFromBeacon[iClient];

	if(IsValidUserIndex(iClient))
		ResetSafePositions(iClient);

	if(bFromBeacon)
	{
		// the beacon spot was already checked as safe, so it becomes the first entry of the fresh history.
		// if they die again before a new sample is taken, their next beacon goes back there
		PushSafePosition(iClient, g_fBeaconRevivePos[iClient]);
		g_bRevivingFromBeacon[iClient] = false;

		// if the body still exists the game revives the player on it (e.g. at the bottom of the pit),
		// so move them to the medic next to the beacon, or to the beacon spot if no medic is around
		new Float:fDestination[3];
		new iMedic = FindReviverNear(iClient, g_fBeaconRevivePos[iClient]);
		if(iMedic)
			pev(iMedic, pev_origin, fDestination);
		else
		{
			fDestination[0] = g_fBeaconRevivePos[iClient][0];
			fDestination[1] = g_fBeaconRevivePos[iClient][1];
			fDestination[2] = g_fBeaconRevivePos[iClient][2];
		}

		engfunc(EngFunc_SetOrigin, iClient, fDestination);
		set_pev(iClient, pev_velocity, {0.0, 0.0, 0.0});

		if(task_exists(TASKID_UNSTUCK+iClient))
			remove_task(TASKID_UNSTUCK+iClient);
		set_task(0.5, "Task_UnstuckPlayer", TASKID_UNSTUCK+iClient);
	}

	new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);

	if(iDeadPlayers == 0)
		g_bWaveIncoming = false;

	// revivers always get the revived player next to them, spawn protection or not.
	// beacon revives were already moved above
	if(!bFromBeacon && IsValidUserIndex(iClient) && pev_valid(iClient))
	{
		new Float:fPlayerOrigin[3];
		pev(iClient, pev_origin, fPlayerOrigin);

		new iMedic = FindReviverNear(iClient, fPlayerOrigin);
		if(iMedic)
		{
			new Float:fOtherOrigin[3];
			pev(iMedic, pev_origin, fOtherOrigin);
			engfunc(EngFunc_SetOrigin, iClient, fOtherOrigin);
			set_pev(iClient, pev_velocity, {0.0, 0.0, 0.0});

			if(task_exists(TASKID_UNSTUCK+iClient))
				remove_task(TASKID_UNSTUCK+iClient);
			set_task(0.5, "Task_UnstuckPlayer", TASKID_UNSTUCK+iClient);
		}
	}

	if(g_fSpawnProtectTime > 0.0 && pev_valid(iClient) && !task_exists(TASKID_SPAWNPROTECT+iClient))
		SpawnProtectEnable(iClient);

	return HAM_IGNORED;
}

/**
 * Finds a living player holding a medkit ready to revive within 150 units of a point.
 *
 * @param iClient Revived player, ignored in the search
 * @param fOrigin Point to search around
 *
 * @return int Player index, 0 if none
 */
FindReviverNear(iClient, const Float:fOrigin[3])
{
	new iOther = -1;
	while((iOther = find_ent_in_sphere(iOther, fOrigin, 150.0)))
	{
		if(iOther == 0 
		|| iOther > MaxClients 
		|| !g_bIsValidReviveBeacon[iOther]
		|| pev(iOther, pev_deadflag) & DEAD_DYING
		|| pev(iOther, pev_deadflag) & DEAD_DEAD
		|| iOther == iClient)
			continue;

		return iOther;
	}

	return 0;
}

/**
 * Timer task to unstuck players after teleportation.
 * Attempts to find valid position if player is stuck.
 *
 * @param iTaskId Task ID containing client index
 *
 * @return void
 */
public Task_UnstuckPlayer(iTaskId)
{
	new iClient = iTaskId-TASKID_UNSTUCK;
	if(is_user_connected(iClient) && is_user_alive(iClient)) 
	{
		static Float:fClientOrigin[3], iHullType;
		static Float:fClientMins[3];
		static Float:fDesiredOrigin[3];
		pev(iClient, pev_origin, fClientOrigin);
		iHullType = pev(iClient, pev_flags) & FL_DUCKING ? HULL_HEAD : HULL_HUMAN;
		if(!IsHullVacant(fClientOrigin, iHullType, iClient) && !get_user_noclip(iClient) && !(pev(iClient,pev_solid) & SOLID_NOT)) 
		{
			pev(iClient, pev_mins, fClientMins);
			fDesiredOrigin[2] = fClientOrigin[2];
			for(new iSize=0; iSize < sizeof g_fSize; ++iSize) 
			{
				fDesiredOrigin[0] = fClientOrigin[0]-fClientMins[0]*g_fSize[iSize][0];
				fDesiredOrigin[1] = fClientOrigin[1]-fClientMins[1]*g_fSize[iSize][1];
				fDesiredOrigin[2] = fClientOrigin[2]-fClientMins[2]*g_fSize[iSize][2];
				if (IsHullVacant(fDesiredOrigin, iHullType, iClient)) 
				{
					engfunc(EngFunc_SetOrigin, iClient, fDesiredOrigin);
					set_pev(iClient,pev_velocity,{0.0,0.0,0.0});
					iSize = sizeof g_fSize;
				}
			}
		}
	}
}

/**
 * Admin command handler for manual respawn of all dead players.
 * Validates admin privileges and respawns players.
 *
 * @param iClient Index of admin using command
 * @param iLevel Required admin level
 * @param iCommandId Command identifier
 *
 * @return PLUGIN_HANDLED Command handled status
 */
public ConsoleCommand_RespawnDeadPlayers(iClient, iLevel, iCommandId)
{
	if (!cmd_access(iClient, iLevel, iCommandId, 1))
		return PLUGIN_HANDLED;

	new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);

	if(iDeadPlayers == 0)
	{
		client_print(iClient, print_console, "%L", iClient, "SVENALTSRV_SURV_RESPAWN_NOONE");
		return PLUGIN_HANDLED;
	}

	RespawnAllPlayers();
	g_bWaveIncoming = false;
	client_print(0, print_center, "%L", LANG_PLAYER, "SVENALTSRV_SURV_RESPAWN");

	return PLUGIN_HANDLED;
}

public ConsoleCommand_SurvivalActivateNow(iClient, iLevel, iCommandId)
{
	if (!cmd_access(iClient, iLevel, iCommandId, 1))
		return PLUGIN_HANDLED;

	SurvivalActivateNow();

	return PLUGIN_HANDLED;
}

/**
 * Function to respawn all dead players immediately.
 * Triggers respawn entity to handle revival.
 *
 * @return void
 */
RespawnAllPlayers()
{
	if(pev_valid(g_hRespawnEnt) && pev_valid(g_hRelayEnt))
		ExecuteHamB(Ham_Use, g_hRespawnEnt, g_hRelayEnt, g_hRelayEnt, 0, 0.0);
	else
		server_print("[WARNING] %s::RespawnAllPlayers() - Not possible to respawn because basic entities are not valid", __BINARY__);
}

/**
 * Checks if a position has space for an entity hull.
 *
 * @param fOrigin Float array containing position coordinates
 * @param iHull Hull type to check
 * @param iClient Player index to ignore in collision
 *
 * @return bool True if position is vacant, false if occupied
 */
bool:IsHullVacant(const Float:fOrigin[3], iHull, iClient) 
{
	static iTrace;
	engfunc(EngFunc_TraceHull, fOrigin, fOrigin, 0, iHull, iClient, iTrace);
	if (!get_tr2(iTrace, TR_StartSolid) || !get_tr2(iTrace, TR_AllSolid)) //get_tr2(tr, TR_InOpen))
		return true;
	
	return false;
}

/**
 * Registers damage event hooks for all monster entities.
 * Used to track combat activity for timer advancement.
 *
 * @return void
 */
RegisterMonsterHooks()
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::RegisterMonsterHooks() - Called", __BINARY__);

	for(new iCursor; iCursor < sizeof g_szMonsterList; iCursor++)
		RegisterHam(Ham_SC_GetDamagePoints, g_szMonsterList[iCursor], "Event_GetDamagePoints_Post", true);
}

/**
 * Recurring task that records a safe position for every living player.
 * These positions are used to place a revive beacon when the player dies somewhere
 * their body can't be reached (bottomless pits, kill triggers, etc).
 *
 * @return void
 */
public Task_SampleSafePositions()
{
	if(!ReviveBeaconsEnabled())
	{
		// turned off mid game, take down any beacon still standing
		for(new iClient = 1; iClient <= MaxClients; iClient++)
		{
			if(g_hReviveBeacon[iClient])
				RemoveReviveBeacon(iClient);
		}
		return;
	}

	new rgPlayers[MAX_PLAYERS], iPlayerCount;
	get_players_ex(rgPlayers, iPlayerCount, GetPlayers_ExcludeDead | GetPlayers_ExcludeHLTV);

	static Float:fOrigin[3];
	for(new iCursor = 0; iCursor < iPlayerCount; iCursor++)
	{
		new iClient = rgPlayers[iCursor];

		// alive again, whatever way they came back (respawn wave, checkpoint, admin...), the beacon must go
		if(g_hReviveBeacon[iClient])
			RemoveReviveBeacon(iClient);

		if(IsPlayerInSafeSpot(iClient, fOrigin))
			PushSafePosition(iClient, fOrigin);
	}
}

/**
 * Determines if the player is currently standing somewhere a beacon could be placed.
 *
 * @param iClient Player index
 * @param fOrigin Output, the player's origin if the spot is safe
 *
 * @return bool True if the current position is safe
 */
bool:IsPlayerInSafeSpot(iClient, Float:fOrigin[3])
{
	new iFlags = pev(iClient, pev_flags);

	// must be standing, not ducking (the beacon spot has to fit a standing player)
	if(!(iFlags & FL_ONGROUND) || (iFlags & FL_DUCKING))
		return false;

	// must be standing on the world itself, not on a door, platform, train, monster or player.
	// FL_ONGROUND is checked above because a null ground entity can also read as 0
	if(pev(iClient, pev_groundentity) != 0)
		return false;

	// ladders are MOVETYPE_FLY, noclip is MOVETYPE_NOCLIP
	if(pev(iClient, pev_movetype) != MOVETYPE_WALK)
		return false;

	// observers or anything else odd
	if(pev(iClient, pev_iuser1) || pev(iClient, pev_solid) == SOLID_NOT)
		return false;

	// waist deep or more in liquid
	if(pev(iClient, pev_waterlevel) >= 2)
		return false;

	static Float:fVelocity[3];
	pev(iClient, pev_velocity, fVelocity);
	if(vector_length(fVelocity) > SAFEPOS_MAX_SPEED)
		return false;

	pev(iClient, pev_origin, fOrigin);

	if(IsHazardousContents(fOrigin))
		return false;

	static Float:fMins[3], Float:fMaxs[3];
	pev(iClient, pev_mins, fMins);
	pev(iClient, pev_maxs, fMaxs);

	// feet level liquid (shallow lava or slime)
	static Float:fFeet[3];
	fFeet[0] = fOrigin[0];
	fFeet[1] = fOrigin[1];
	fFeet[2] = fOrigin[2] + fMins[2] + 1.0;
	if(IsHazardousContents(fFeet))
		return false;

	if(!HasFloorUnderBox(fOrigin, fMins, fMaxs, iClient))
		return false;

	if(IsBoxInHazardTrigger(fOrigin, fMins, fMaxs))
		return false;

	return true;
}

/**
 * Checks that all four bottom corners of a box have world floor right below them.
 * Prevents a position where the player is half off a ledge from counting as safe.
 *
 * @param fOrigin Box origin
 * @param fMins Box mins (relative)
 * @param fMaxs Box maxs (relative)
 * @param iIgnore Entity to ignore in traces
 *
 * @return bool True if every corner has floor
 */
bool:HasFloorUnderBox(const Float:fOrigin[3], const Float:fMins[3], const Float:fMaxs[3], iIgnore)
{
	new iTrace = create_tr2();
	new bool:bResult = true;
	new Float:fStart[3], Float:fEnd[3], Float:fFraction;

	for(new iCorner = 0; iCorner < 4; iCorner++)
	{
		fStart[0] = fOrigin[0] + ((iCorner & 1) ? (fMaxs[0] - SAFEPOS_CORNER_INSET) : (fMins[0] + SAFEPOS_CORNER_INSET));
		fStart[1] = fOrigin[1] + ((iCorner & 2) ? (fMaxs[1] - SAFEPOS_CORNER_INSET) : (fMins[1] + SAFEPOS_CORNER_INSET));
		fStart[2] = fOrigin[2] + fMins[2] + 1.0;

		fEnd[0] = fStart[0];
		fEnd[1] = fStart[1];
		fEnd[2] = fStart[2] - SAFEPOS_FLOOR_TRACE_DIST;

		engfunc(EngFunc_TraceLine, fStart, fEnd, IGNORE_MONSTERS, iIgnore, iTrace);
		get_tr2(iTrace, TR_flFraction, fFraction);

		// nothing below this corner, or the floor there is a brush entity (door, platform, breakable...)
		if(fFraction >= 1.0 || get_tr2(iTrace, TR_pHit) > 0)
		{
			bResult = false;
			break;
		}
	}

	free_tr2(iTrace);
	return bResult;
}

/**
 * Checks if a point is inside lava or slime.
 *
 * @param fPoint Point to check
 *
 * @return bool True if hazardous
 */
bool:IsHazardousContents(const Float:fPoint[3])
{
	new iContents = engfunc(EngFunc_PointContents, fPoint);
	return (iContents == CONTENTS_LAVA || iContents == CONTENTS_SLIME);
}

/**
 * Checks if a box overlaps any active hazard trigger (trigger_hurt, trigger_teleport).
 * The box is extended downwards a little so hurt triggers placed right on the floor surface also count.
 *
 * @param fOrigin Box origin
 * @param fMins Box mins (relative)
 * @param fMaxs Box maxs (relative)
 *
 * @return bool True if the box touches a hazard trigger
 */
bool:IsBoxInHazardTrigger(const Float:fOrigin[3], const Float:fMins[3], const Float:fMaxs[3])
{
	new Float:fBoxMin[3], Float:fBoxMax[3];
	for(new i = 0; i < 3; i++)
	{
		fBoxMin[i] = fOrigin[i] + fMins[i];
		fBoxMax[i] = fOrigin[i] + fMaxs[i];
	}
	fBoxMin[2] -= SAFEPOS_FLOOR_TRACE_DIST;

	new Float:fEntMin[3], Float:fEntMax[3], Float:fDamage;
	for(new iClass = 0; iClass < sizeof g_szHazardTriggers; iClass++)
	{
		new iEnt = 0;
		while((iEnt = find_ent_by_class(iEnt, g_szHazardTriggers[iClass])))
		{
			if(!pev_valid(iEnt))
				continue;

			// toggled off triggers are SOLID_NOT
			if(pev(iEnt, pev_solid) != SOLID_TRIGGER)
				continue;

			// negative damage trigger_hurt heals, that's fine to stand in
			if(iClass == 0)
			{
				pev(iEnt, pev_dmg, fDamage);
				if(fDamage <= 0.0)
					continue;
			}

			pev(iEnt, pev_absmin, fEntMin);
			pev(iEnt, pev_absmax, fEntMax);

			if(fBoxMin[0] <= fEntMax[0] && fBoxMax[0] >= fEntMin[0]
			&& fBoxMin[1] <= fEntMax[1] && fBoxMax[1] >= fEntMin[1]
			&& fBoxMin[2] <= fEntMax[2] && fBoxMax[2] >= fEntMin[2])
				return true;
		}
	}

	return false;
}

/**
 * Adds a position to the player's safe position history.
 *
 * @param iClient Player index
 * @param fOrigin Position to store
 *
 * @return void
 */
PushSafePosition(iClient, const Float:fOrigin[3])
{
	new iSlot = g_iSafePosHead[iClient];

	g_fSafePosHistory[iClient][iSlot][0] = fOrigin[0];
	g_fSafePosHistory[iClient][iSlot][1] = fOrigin[1];
	g_fSafePosHistory[iClient][iSlot][2] = fOrigin[2];
	g_fSafePosTime[iClient][iSlot] = get_gametime();

	g_iSafePosHead[iClient] = (iSlot + 1) % SAFEPOS_HISTORY_SIZE;

	if(g_iSafePosCount[iClient] < SAFEPOS_HISTORY_SIZE)
		g_iSafePosCount[iClient]++;
}

/**
 * Clears the player's safe position history.
 *
 * @param iClient Player index
 * @param bClearDeathPos Also forget the position stored at death
 *
 * @return void
 */
ResetSafePositions(iClient, bool:bClearDeathPos = true)
{
	g_iSafePosHead[iClient] = 0;
	g_iSafePosCount[iClient] = 0;

	if(bClearDeathPos)
	{
		g_bHasDeathSafePos[iClient] = false;
		RemoveReviveBeacon(iClient);

		if(task_exists(TASKID_BEACONSPAWN+iClient))
			remove_task(TASKID_BEACONSPAWN+iClient);
	}
}

/**
 * Revive beacons need the plugin, survival mode and amx_survival_revive_beacons all enabled.
 *
 * @return bool True if beacons may be used
 */
bool:ReviveBeaconsEnabled()
{
	return g_bPluginEnabled && g_iSurvivalMode != SURVMODE_DISABLED && g_bReviveBeacons;
}

/**
 * Called on death. Remembers how and where the player died, then waits BEACON_SPAWN_DELAY
 * seconds (so the body can settle) before deciding if a beacon is needed.
 *
 * @param iClient Player index
 * @param iShouldGib Gib mode passed to Killed
 *
 * @return void
 */
ScheduleReviveBeacon(iClient, iShouldGib)
{
	if(!ReviveBeaconsEnabled() || !IsValidUserIndex(iClient) || !is_user_connected(iClient))
		return;

	RemoveReviveBeacon(iClient);

	// gibbed players are hidden with EF_NODRAW by the time Killed post runs
	g_bDiedGibbed[iClient] = (iShouldGib == GIB_ALWAYS) || (pev(iClient, pev_effects) & EF_NODRAW);
	pev(iClient, pev_origin, g_fDeathOrigin[iClient]);

	if(task_exists(TASKID_BEACONSPAWN+iClient))
		remove_task(TASKID_BEACONSPAWN+iClient);

	new rgParams[1];
	rgParams[0] = get_user_userid(iClient);
	set_task(BEACON_SPAWN_DELAY, "Task_DecideReviveBeacon", TASKID_BEACONSPAWN+iClient, rgParams, sizeof rgParams);
}

/**
 * Runs BEACON_SPAWN_DELAY seconds after death. Spawns a beacon only if the body can't be revived normally:
 * the player was gibbed, or there is no clear line from the beacon position to the body.
 *
 * @param rgParams [0] userid of the player when they died
 * @param iTaskId Task ID containing client index
 *
 * @return void
 */
public Task_DecideReviveBeacon(const rgParams[], iTaskId)
{
	new iClient = iTaskId - TASKID_BEACONSPAWN;

	// beacons turned off in the meantime
	if(!ReviveBeaconsEnabled())
		return;

	// gone, someone else in the slot, or already back
	if(!is_user_connected(iClient) || get_user_userid(iClient) != rgParams[0] || is_user_alive(iClient))
		return;

	static Float:fBeaconPos[3];
	if(!GetReviveBeaconPosition(iClient, fBeaconPos))
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Task_DecideReviveBeacon() - Client %d has no beacon position", __BINARY__, iClient);
		return;
	}

	if(g_bDiedGibbed[iClient])
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Task_DecideReviveBeacon() - Client %d was gibbed, spawning beacon", __BINARY__, iClient);
		SpawnReviveBeacon(iClient, fBeaconPos);
		return;
	}

	// body position: where it settled, unless the player is already observing (then the origin is the camera)
	static Float:fBodyPos[3];
	if(pev(iClient, pev_iuser1))
	{
		fBodyPos[0] = g_fDeathOrigin[iClient][0];
		fBodyPos[1] = g_fDeathOrigin[iClient][1];
		fBodyPos[2] = g_fDeathOrigin[iClient][2];
	}
	else
		pev(iClient, pev_origin, fBodyPos);

	new iTrace = create_tr2();
	engfunc(EngFunc_TraceLine, fBeaconPos, fBodyPos, IGNORE_MONSTERS, iClient, iTrace);
	new Float:fFraction;
	get_tr2(iTrace, TR_flFraction, fFraction);
	free_tr2(iTrace);

	if(fFraction < 1.0)
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Task_DecideReviveBeacon() - Client %d body is out of sight (fraction %.2f), spawning beacon", __BINARY__, iClient, fFraction);
		SpawnReviveBeacon(iClient, fBeaconPos);
	}
	else if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::Task_DecideReviveBeacon() - Client %d body is reachable, no beacon", __BINARY__, iClient);
}

/**
 * Spawns a revive beacon for a dead player where GetReviveBeaconPosition() says it should go.
 * The beacon is an info_target flagged as a player ally that reports itself as revivable,
 * so medics can revive it like a dead monster. Reviving it revives the player at that spot.
 *
 * @param iClient Player index
 *
 * @return void
 */
SpawnReviveBeacon(iClient, const Float:fBeaconPos[3])
{
	if(!IsValidUserIndex(iClient))
		return;

	RemoveReviveBeacon(iClient);

	new Float:fPosition[3];
	fPosition[0] = fBeaconPos[0];
	fPosition[1] = fBeaconPos[1];
	fPosition[2] = fBeaconPos[2];

	new iBeacon = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, BEACON_CLASSNAME));
	if(!pev_valid(iBeacon))
		return;

	set_pev(iBeacon, pev_targetname, BEACON_TARGETNAME);
	dllfunc(DLLFunc_Spawn, iBeacon);

	engfunc(EngFunc_SetModel, iBeacon, BEACON_MODEL);

	// small box with its bottom at the origin, so dropping it rests the model base on the floor
	engfunc(EngFunc_SetSize, iBeacon, Float:{-8.0, -8.0, 0.0}, Float:{8.0, 8.0, 16.0});
	engfunc(EngFunc_SetOrigin, iBeacon, fPosition);

	// fPosition is the player hull center, let the engine find the floor below it
	if(engfunc(EngFunc_DropToFloor, iBeacon) != 1)
	{
		// stuck or no floor within reach, fall back to the hull bottom
		fPosition[2] -= 36.0;
		engfunc(EngFunc_SetOrigin, iBeacon, fPosition);

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::SpawnReviveBeacon() - DropToFloor failed for client %d, using hull bottom", __BINARY__, iClient);
	}

	// the owner is revived at the spot we picked (a player hull center), not at the model's origin
	g_fBeaconRevivePos[iClient][0] = fBeaconPos[0];
	g_fBeaconRevivePos[iClient][1] = fBeaconPos[1];
	g_fBeaconRevivePos[iClient][2] = fBeaconPos[2];

	set_pev(iBeacon, pev_solid, SOLID_NOT);
	set_pev(iBeacon, pev_movetype, MOVETYPE_NONE);
	set_pev(iBeacon, pev_effects, pev(iBeacon, pev_effects) & ~EF_NODRAW);
	set_pev(iBeacon, pev_sequence, 0);
	set_pev(iBeacon, pev_framerate, 1.0);
	set_pev(iBeacon, pev_animtime, get_gametime());

	// tint the beacon with the owner's colors
	set_pev(iBeacon, pev_colormap, GetPlayerColormap(iClient));

	// "dead", so whatever looks for revivable bodies considers it
	set_pev(iBeacon, pev_deadflag, DEAD_DEAD);
	set_pev(iBeacon, pev_owner, iClient);

	g_hReviveBeacon[iClient] = iBeacon;

	// medics can only revive allies
	ExecuteHamB(Ham_SC_SetPlayerAlly, iBeacon, true);

	// start beeping right away
	set_pev(iBeacon, pev_nextthink, get_gametime() + 0.1);

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::SpawnReviveBeacon() - Spawned beacon %d for client %d at %.1f %.1f %.1f", __BINARY__, iBeacon, iClient, fPosition[0], fPosition[1], fPosition[2]);
}

/**
 * Builds a colormap value (topcolor | bottomcolor << 8) from the player's color settings,
 * the same format the engine uses for colormapped models on non-player entities.
 *
 * @param iClient Player index
 *
 * @return int Colormap value
 */
GetPlayerColormap(iClient)
{
	new szColor[8];

	get_user_info(iClient, "topcolor", szColor, charsmax(szColor));
	new iTopColor = clamp(str_to_num(szColor), 0, 255);

	get_user_info(iClient, "bottomcolor", szColor, charsmax(szColor));
	new iBottomColor = clamp(str_to_num(szColor), 0, 255);

	return iTopColor | (iBottomColor << 8);
}

/**
 * Removes the player's revive beacon, if any.
 * Flags it with FL_KILLME instead of removing it right away, because this can run
 * inside a hook on the beacon itself (the medkit may still be using it this frame).
 *
 * @param iClient Player index
 *
 * @return void
 */
RemoveReviveBeacon(iClient)
{
	new iBeacon = g_hReviveBeacon[iClient];
	g_hReviveBeacon[iClient] = 0;

	if(iBeacon > 0 && pev_valid(iBeacon))
	{
		new szTargetName[MAX_NAME_LENGTH];
		pev(iBeacon, pev_targetname, szTargetName, charsmax(szTargetName));
		if(equal(szTargetName, BEACON_TARGETNAME))
		{
			set_pev(iBeacon, pev_deadflag, DEAD_NO);
			set_pev(iBeacon, pev_effects, pev(iBeacon, pev_effects) | EF_NODRAW);
			set_pev(iBeacon, pev_flags, pev(iBeacon, pev_flags) | FL_KILLME);
		}
	}
}

/**
 * Returns the player that owns a revive beacon.
 *
 * @param iEnt Entity index
 *
 * @return int Player index, 0 if the entity isn't a live beacon
 */
GetBeaconOwner(iEnt)
{
	if(iEnt <= MaxClients || !pev_valid(iEnt))
		return 0;

	for(new iClient = 1; iClient <= MaxClients; iClient++)
	{
		if(g_hReviveBeacon[iClient] == iEnt)
			return iClient;
	}

	return 0;
}

/**
 * Pre-hook for Ham_SC_IsRevivable on info_target. Beacons are always revivable.
 *
 * @param iEnt Entity index
 *
 * @return HAM_SUPERCEDE for beacons, HAM_IGNORED otherwise
 */
public HamForward_BeaconIsRevivable_Pre(iEnt)
{
	if(!GetBeaconOwner(iEnt))
		return HAM_IGNORED;

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HamForward_BeaconIsRevivable_Pre() - Called on beacon %d", __BINARY__, iEnt);

	SetHamReturnInteger(1);
	return HAM_SUPERCEDE;
}

/**
 * Pre-hook for Ham_Think on info_target. Beacons ring a low bell every few seconds so they can be found.
 *
 * @param iEnt Entity index
 *
 * @return HAM_SUPERCEDE for beacons, HAM_IGNORED otherwise
 */
public HamForward_BeaconThink_Pre(iEnt)
{
	if(!GetBeaconOwner(iEnt))
		return HAM_IGNORED;

	emit_sound(iEnt, CHAN_ITEM, BEACON_SOUND, VOL_NORM, ATTN_NORM, 0, BEACON_SOUND_PITCH);
	set_pev(iEnt, pev_nextthink, get_gametime() + BEACON_SOUND_INTERVAL);

	return HAM_SUPERCEDE;
}

public HamForward_BeaconEndRevive_Pre(iEnt, Float:fTimeUntilRevive)
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HamForward_BeaconEndRevive_Pre() - Called on %d (time %.2f), beacon owner: %d", __BINARY__, iEnt, fTimeUntilRevive, GetBeaconOwner(iEnt));

	new iClient = GetBeaconOwner(iEnt);
	if(!iClient)
		return HAM_IGNORED;

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::HandleBeaconRevive() - Beacon %d revived, owner is client %d", __BINARY__, iEnt, iClient);

	// g_fBeaconRevivePos was stored when the beacon was spawned

	RemoveReviveBeacon(iClient);

	if(!is_user_connected(iClient) || is_user_alive(iClient))
		return HAM_SUPERCEDE;

	g_bRevivingFromBeacon[iClient] = true;
	RevivePlayerNow(iClient);

	return HAM_SUPERCEDE;
}

// public FrameNext_BeaconRevive_After(iUserId)
// {
// 	new iClient = find_player_ex(FindPlayer_MatchUserId, iUserId);
// 	if(!iClient || !is_user_alive(iClient))
// 		return;

// 	TeleportToBeaconRevivePos(iClient);
// 	g_bRevivingFromBeacon[iClient] = false;

// 	if(task_exists(TASKID_UNSTUCK+iClient))
// 		remove_task(TASKID_UNSTUCK+iClient);
// 	set_task(0.5, "Task_UnstuckPlayer", TASKID_UNSTUCK+iClient);
// }

/**
 * Brings a dead player back to life.
 *
 * @param iClient Player index
 *
 * @return void
 */
RevivePlayerNow(iClient)
{
	// same path a medkit uses on a player body
	engfunc(EngFunc_SetOrigin, iClient, g_fBeaconRevivePos[iClient]);
	set_pev(iClient, pev_velocity, {0.0, 0.0, 0.0});
	ExecuteHamB(Ham_SC_EndRevive, iClient, 0.0);

	if(is_user_alive(iClient))
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::RevivePlayerNow() - Client %d revived with EndRevive", __BINARY__, iClient);
		return;
	}
}

/**
 * Picks the best position from the player's history.
 * Prefers the newest sample that is at least SAFEPOS_PREFERRED_AGE seconds older than fReferenceTime,
 * falls back to the newest one that is still usable.
 *
 * @param iClient Player index
 * @param fOut Output position
 * @param fReferenceTime Time to measure sample age against (usually the time of death)
 *
 * @return bool True if a position was found
 */
bool:GetSafePositionFromHistory(iClient, Float:fOut[3], Float:fReferenceTime)
{
	new iFallbackSlot = -1;
	static Float:fCandidate[3];

	for(new iAge = 0; iAge < g_iSafePosCount[iClient]; iAge++)
	{
		// walk from newest to oldest
		new iSlot = (g_iSafePosHead[iClient] - 1 - iAge + SAFEPOS_HISTORY_SIZE) % SAFEPOS_HISTORY_SIZE;

		fCandidate[0] = g_fSafePosHistory[iClient][iSlot][0];
		fCandidate[1] = g_fSafePosHistory[iClient][iSlot][1];
		fCandidate[2] = g_fSafePosHistory[iClient][iSlot][2];

		// something may have moved into this spot since we sampled it
		if(!IsSpotClearForPlayer(fCandidate, iClient))
			continue;

		if(fReferenceTime - g_fSafePosTime[iClient][iSlot] >= SAFEPOS_PREFERRED_AGE)
		{
			fOut[0] = fCandidate[0];
			fOut[1] = fCandidate[1];
			fOut[2] = fCandidate[2];
			return true;
		}

		if(iFallbackSlot == -1)
			iFallbackSlot = iSlot;
	}

	if(iFallbackSlot != -1)
	{
		fOut[0] = g_fSafePosHistory[iClient][iFallbackSlot][0];
		fOut[1] = g_fSafePosHistory[iClient][iFallbackSlot][1];
		fOut[2] = g_fSafePosHistory[iClient][iFallbackSlot][2];
		return true;
	}

	return false;
}

/**
 * Saves the safe position for a player that just died, so it survives the history reset on respawn.
 *
 * @param iClient Player index
 *
 * @return void
 */
StoreDeathSafePosition(iClient)
{
	if(!IsValidUserIndex(iClient))
		return;

	g_bHasDeathSafePos[iClient] = GetSafePositionFromHistory(iClient, g_fDeathSafePos[iClient], get_gametime());

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
	{
		if(g_bHasDeathSafePos[iClient])
			server_print("[DEBUG] %s::StoreDeathSafePosition() - %N (%d) died, %d samples, safe position %.1f %.1f %.1f", __BINARY__, iClient, iClient, g_iSafePosCount[iClient], g_fDeathSafePos[iClient][0], g_fDeathSafePos[iClient][1], g_fDeathSafePos[iClient][2]);
		else
			server_print("[DEBUG] %s::StoreDeathSafePosition() - %N (%d) died, %d samples, no safe position (will use spawn point)", __BINARY__, iClient, iClient, g_iSafePosCount[iClient]);
	}
}

/**
 * Returns where a revive beacon for this player should be placed.
 * Call this when spawning the beacon: the position is validated again at that moment
 * (doors, platforms or players may have moved in) and nudged if needed.
 * Falls back to the most recently activated spawn point if the player has no usable safe position.
 *
 * @param iClient Player index
 * @param fOut Output position (player origin, i.e. hull center)
 *
 * @return bool True if a position was found
 */
bool:GetReviveBeaconPosition(iClient, Float:fOut[3])
{
	if(!IsValidUserIndex(iClient))
		return false;

	if(g_bHasDeathSafePos[iClient] && FindClearSpotNear(g_fDeathSafePos[iClient], fOut, iClient))
		return true;

	static Float:fSpawnOrigin[3];
	if(GetLatestSpawnPointOrigin(fSpawnOrigin) && FindClearSpotNear(fSpawnOrigin, fOut, iClient))
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::GetReviveBeaconPosition() - Client %d using spawn point fallback", __BINARY__, iClient);

		return true;
	}

	if(GetAlivePlayerFallbackPosition(iClient, fOut))
		return true;

	return false;
}

/**
 * Last resort for GetReviveBeaconPosition(): place the beacon next to a living player,
 * starting with the one closest to where the dead player died.
 * If no clear spot is found next to anyone, the beacon goes right on the closest grounded player
 * (it's SOLID_NOT, and the revived player gets unstuck anyway).
 *
 * @param iClient Dead player index
 * @param fOut Output position
 *
 * @return bool True if anyone is alive to put the beacon next to
 */
bool:GetAlivePlayerFallbackPosition(iClient, Float:fOut[3])
{
	new rgPlayers[MAX_PLAYERS], iPlayerCount;
	get_players_ex(rgPlayers, iPlayerCount, GetPlayers_ExcludeDead | GetPlayers_ExcludeHLTV);

	if(iPlayerCount == 0)
		return false;

	// order living players by distance to the death spot (tiny list, a selection sort is fine)
	new Float:rgDistances[MAX_PLAYERS];
	new Float:fOrigin[3];
	for(new i = 0; i < iPlayerCount; i++)
	{
		pev(rgPlayers[i], pev_origin, fOrigin);
		rgDistances[i] = get_distance_f(fOrigin, g_fDeathOrigin[iClient]);
	}

	for(new i = 0; i < iPlayerCount - 1; i++)
	{
		new iBest = i;
		for(new j = i + 1; j < iPlayerCount; j++)
		{
			if(rgDistances[j] < rgDistances[iBest])
				iBest = j;
		}

		if(iBest != i)
		{
			new iTempPlayer = rgPlayers[i];
			rgPlayers[i] = rgPlayers[iBest];
			rgPlayers[iBest] = iTempPlayer;

			new Float:fTempDistance = rgDistances[i];
			rgDistances[i] = rgDistances[iBest];
			rgDistances[iBest] = fTempDistance;
		}
	}

	new iFirstGrounded = 0;
	for(new i = 0; i < iPlayerCount; i++)
	{
		new iAlive = rgPlayers[i];
		if(iAlive == iClient || !(pev(iAlive, pev_flags) & FL_ONGROUND))
			continue;

		if(!iFirstGrounded)
			iFirstGrounded = iAlive;

		pev(iAlive, pev_origin, fOrigin);

		// the living player blocks their own spot, so this ends up searching the spots around them
		if(FindClearSpotNear(fOrigin, fOut, iClient))
		{
			server_print("[BEACON] %s::GetAlivePlayerFallbackPosition() - Client %d using spot next to %N", __BINARY__, iClient, iAlive);
			return true;
		}
	}

	if(iFirstGrounded)
	{
		pev(iFirstGrounded, pev_origin, fOut);
		server_print("[BEACON] %s::GetAlivePlayerFallbackPosition() - Client %d using %N's exact position", __BINARY__, iClient, iFirstGrounded);
		return true;
	}

	return false;
}

/**
 * Gets the origin of the most recently activated spawn point (the latest checkpoint).
 *
 * @param fOut Output position
 *
 * @return bool True if there is an available spawn point
 */
bool:GetLatestSpawnPointOrigin(Float:fOut[3])
{
	if(!g_rgAvailableSpawnPoints)
		return false;

	// activated spawn points are pushed at the end, so walk backwards
	for(new iIndex = ArraySize(g_rgAvailableSpawnPoints) - 1; iIndex >= 0; iIndex--)
	{
		new iEnt = ArrayGetCell(g_rgAvailableSpawnPoints, iIndex);
		if(pev_valid(iEnt))
		{
			pev(iEnt, pev_origin, fOut);
			return true;
		}
	}

	return false;
}

/**
 * Checks if a standing player hull fits at a position, counting players and monsters as obstacles.
 *
 * @param fOrigin Position to check
 * @param iIgnore Entity to ignore
 *
 * @return bool True if the hull fits
 */
bool:IsSpotClearForPlayer(const Float:fOrigin[3], iIgnore)
{
	new iTrace = create_tr2();
	engfunc(EngFunc_TraceHull, fOrigin, fOrigin, DONT_IGNORE_MONSTERS, HULL_HUMAN, iIgnore, iTrace);
	new bool:bClear = !get_tr2(iTrace, TR_StartSolid) && !get_tr2(iTrace, TR_AllSolid) && get_tr2(iTrace, TR_InOpen);
	free_tr2(iTrace);

	return bClear;
}

/**
 * Finds a clear, non hazardous position for a standing player at or near fOrigin.
 * If fOrigin is blocked, tries the same offset pattern as the unstuck code and drops the result to the floor.
 *
 * @param fOrigin Desired position
 * @param fOut Output position
 * @param iIgnore Entity to ignore
 *
 * @return bool True if a position was found
 */
bool:FindClearSpotNear(const Float:fOrigin[3], Float:fOut[3], iIgnore)
{
	new const Float:fHullMins[3] = { -16.0, -16.0, -36.0 };
	new const Float:fHullMaxs[3] = { 16.0, 16.0, 36.0 };

	if(IsSpotClearForPlayer(fOrigin, iIgnore) && !IsBoxInHazardTrigger(fOrigin, fHullMins, fHullMaxs))
	{
		fOut[0] = fOrigin[0];
		fOut[1] = fOrigin[1];
		fOut[2] = fOrigin[2];
		return true;
	}

	static Float:fCandidate[3];
	for(new iSize = 0; iSize < sizeof g_fSize; iSize++)
	{
		fCandidate[0] = fOrigin[0] - fHullMins[0] * g_fSize[iSize][0];
		fCandidate[1] = fOrigin[1] - fHullMins[1] * g_fSize[iSize][1];
		fCandidate[2] = fOrigin[2] - fHullMins[2] * g_fSize[iSize][2];

		if(!IsSpotClearForPlayer(fCandidate, iIgnore))
			continue;

		if(!DropToFloor(fCandidate, iIgnore))
			continue;

		if(IsHazardousContents(fCandidate) || IsBoxInHazardTrigger(fCandidate, fHullMins, fHullMaxs))
			continue;

		if(!HasFloorUnderBox(fCandidate, fHullMins, fHullMaxs, iIgnore))
			continue;

		fOut[0] = fCandidate[0];
		fOut[1] = fCandidate[1];
		fOut[2] = fCandidate[2];
		return true;
	}

	return false;
}

/**
 * Moves a standing player hull position down until it rests on something.
 *
 * @param fOrigin Position, modified in place
 * @param iIgnore Entity to ignore
 *
 * @return bool True if a floor was found within SAFEPOS_DROP_DIST
 */
bool:DropToFloor(Float:fOrigin[3], iIgnore)
{
	new Float:fEnd[3], Float:fFraction;
	fEnd[0] = fOrigin[0];
	fEnd[1] = fOrigin[1];
	fEnd[2] = fOrigin[2] - SAFEPOS_DROP_DIST;

	new iTrace = create_tr2();
	engfunc(EngFunc_TraceHull, fOrigin, fEnd, IGNORE_MONSTERS, HULL_HUMAN, iIgnore, iTrace);
	get_tr2(iTrace, TR_flFraction, fFraction);

	new bool:bFound = false;
	if(!get_tr2(iTrace, TR_StartSolid) && fFraction < 1.0)
	{
		get_tr2(iTrace, TR_vecEndPos, fOrigin);
		bFound = true;
	}

	free_tr2(iTrace);
	return bFound;
}
