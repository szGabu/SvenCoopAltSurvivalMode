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

#define PLUGIN_NAME						"Sven Co-op Alternative Survival Mode Management"
#define PLUGIN_VERSION					"RC-25w23a"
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

new Array:g_rgAvailableSpawnPoints;
new bool:g_bEmergencySpawning = false;

new bool:g_bHasCustomActivator = false;
new g_szCustomActivator[MAX_NAME_LENGTH] = "";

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

	RegisterHam(Ham_Killed, "player", "Event_PlayerKilled_Post", true);
	RegisterHam(Ham_Use, "game_end", "Event_GameEnd", false);

	register_concmd("amx_respawn", "Command_RespawnDeadPlayers", ADMIN_BAN, "Respawns All Players"); 

	register_concmd("amx_survival_activate_now", "Command_SurvivalActivateNow", ADMIN_BAN, "Tries to activate survival mode"); 
 
	RegisterHam(Ham_Use, "info_player_deathmatch", "Event_SpawnActivation_Pre", false); // deathmatch implies dm2 as well
	RegisterHam(Ham_Use, "info_player_coop", "Event_SpawnActivation_Pre", false); // coop implies start as well
	RegisterHam(Ham_Use, "info_player_deathmatch", "Event_SpawnActivation_Post", true); // ditto
	RegisterHam(Ham_Use, "info_player_coop", "Event_SpawnActivation_Post", true); // ditto

	RegisterHam(Ham_Use, "trigger_respawn", "Event_SpawnActivation_Post", true);  
	
	RegisterHam(Ham_SC_EndRevive, "player", "Event_PlayerRevived_Post", true);
	RegisterHam(Ham_SC_Player_SpecialSpawn, "player", "Event_PlayerRevived_Post", true);
	RegisterHam(Ham_Weapon_SecondaryAttack, "weapon_medkit", "Event_PrepareRevive");
	RegisterHam(Ham_Weapon_RetireWeapon, "weapon_medkit", "Event_RetireMedkit_Post", true);

	RegisterHam(Ham_Spawn, "player", "Event_PlayerSpawn_Pre");
	RegisterHam(Ham_Spawn, "player", "HamForward_PlayerSpawn_Post", true);

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::plugin_cfg() - Done Hooking Events", __BINARY__);
	
	//add custom 
	g_bAllDead = false;
	g_bWaveIncoming = false;
	g_bInfoActivated = false;
	
	RegisterMonsterHooks();

	set_task(1.0, "Task_ClockFunction", TASKID_CLOCKFUNCTION, _, _, "b");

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

public Event_GameEnd()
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
public Event_PrepareRevive(iWeapon)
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
public Event_RetireMedkit_Post(iWeapon)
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
public Event_PlayerKilled_Post(iClient)
{
	if(!g_bPluginEnabled)
		return;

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
			server_print("[DEBUG] %s::Event_PlayerKilled_Post() - Called on %N", __BINARY__, iClient);
		else
			server_print("[DEBUG] %s::Event_PlayerKilled_Post() - Called on Player %d (Disconnected)", __BINARY__, iClient);
	}

	g_bIsValidReviveBeacon[iClient] = false;
	
	if(g_bSurvivalEnabled && !g_bGameEnded)
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Event_PlayerKilled_Post() - Survival is enabled", __BINARY__);

		new iAlivePlayers = get_playersnum_ex(GetPlayers_ExcludeDead);

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Event_PlayerKilled_Post() - iAlivePlayers is %d", __BINARY__, iAlivePlayers);

		if(iAlivePlayers == 0)
		{
			if(g_iPluginFlags & AMX_FLAG_DEBUG)
				server_print("[DEBUG] %s::Event_PlayerKilled_Post() - No more living players, ending game.", __BINARY__);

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
public Event_SpawnActivation_Pre(iSpawnPoint)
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
		server_print("[DEBUG] %s::Event_SpawnActivation_Pre() - Called on %d (%s)", __BINARY__, iSpawnPoint, szTargetName);
		server_print("[DEBUG] %s::Event_SpawnActivation_Pre() - We have %d possible spawn points.", __BINARY__, ArraySize(g_rgAvailableSpawnPoints));
	}

	new iSpawnPointIndex = ArrayFindValue(g_rgAvailableSpawnPoints, iSpawnPoint);

	if(iSpawnPointIndex == -1)
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Event_SpawnActivation_Pre() - %d didn't exist in the spawns, adding it. (it was activated)", __BINARY__, iSpawnPoint);
		ArrayPushCell(g_rgAvailableSpawnPoints, iSpawnPoint);
	}
	else 
	{
		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Event_SpawnActivation_Pre() - %d existed in spawns, removing it. (it was deactivated)", __BINARY__, iSpawnPoint);
		ArrayDeleteItem(g_rgAvailableSpawnPoints, iSpawnPointIndex);
	}

	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::Event_SpawnActivation_Pre() - We have %d possible spawn points.", __BINARY__, ArraySize(g_rgAvailableSpawnPoints));

	if(ArraySize(g_rgAvailableSpawnPoints) == 0)
	{
		//no more spawns
		//saving last activation to create emergency spawns

		if(g_iPluginFlags & AMX_FLAG_DEBUG)
			server_print("[DEBUG] %s::Event_SpawnActivation_Pre() - No more spawns, activating emergency spawns.", __BINARY__);
			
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
public Event_SpawnActivation_Post()
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::Event_SpawnActivation_Post() - Called", __BINARY__);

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

public Event_PlayerSpawn_Pre(iClient)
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
public Event_PlayerRevived_Post(iClient)
{
	if(g_iPluginFlags & AMX_FLAG_DEBUG)
		server_print("[DEBUG] %s::Event_PlayerRevived_Post() - Called on client %d", __BINARY__, iClient);

	new iDeadPlayers = get_playersnum_ex(GetPlayers_ExcludeAlive);

	if(iDeadPlayers == 0)
		g_bWaveIncoming = false;

	if(g_fSpawnProtectTime > 0.0)
	{
		if(pev_valid(iClient) && !task_exists(TASKID_SPAWNPROTECT+iClient))
		{
			new Float:fPlayerOrigin[3];
			new iOther = -1;
			pev(iClient, pev_origin, fPlayerOrigin);
			while((iOther = find_ent_in_sphere(iOther, fPlayerOrigin, 150.0)))
			{
				if(iOther == 0 
				|| iOther > MaxClients 
				|| !g_bIsValidReviveBeacon[iOther]
				|| pev(iOther, pev_deadflag) & DEAD_DYING
				|| pev(iOther, pev_deadflag) & DEAD_DEAD
				|| iOther == iClient
				|| !pev_valid(iClient))
					continue;

				new Float:fOtherOrigin[3];
				pev(iOther, pev_origin, fOtherOrigin);
				set_pev(iClient, pev_origin, fOtherOrigin);
				set_task(0.5, "Task_UnstuckPlayer", TASKID_UNSTUCK+iClient);
				break;
			}
			SpawnProtectEnable(iClient);
		}
	}

	return HAM_IGNORED;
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
public Command_RespawnDeadPlayers(iClient, iLevel, iCommandId)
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

public Command_SurvivalActivateNow(iClient, iLevel, iCommandId)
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
