/* Copyright (C) 2003-2015 LiveCode Ltd.

This file is part of LiveCode.

LiveCode is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

LiveCode is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License
along with LiveCode.  If not see <http://www.gnu.org/licenses/>.  */

#include "lnxprefix.h"

#include "globdefs.h"
#include "filedefs.h"
#include "objdefs.h"
#include "parsedef.h"

#include "object.h"
#include "stack.h"
#include "card.h"
#include "mcerror.h"
//#include "execpt.h"
#include "param.h"
#include "handler.h"
#include "util.h"
#include "globals.h"
#include "ports.cpp"

#include "lnxdc.h"
#include "lnxmplayer.h"

#include "osspec.h"

#include <sys/stat.h>
#include <sys/wait.h>
#include <poll.h>
#include <signal.h>

// On FreeBSD and Haiku, the *64 functions/types don't exist - the standard
// functions are already 64-bit aware when _FILE_OFFSET_BITS=64 is defined.
#if defined(BSD) || defined(__HAIKU__)
#define stat64 stat
#define fstat64 fstat
#define lstat64 lstat
#endif

#include <unistd.h>
#include <limits.h>

#define C_PLAYER_CMD "/usr/bin/mplayer"
#define C_PLAYER_ARG "/usr/bin/mplayer -vo x11 -slave -wid %d" 

extern char **environ;

#define READ 0
#define WRITE 1


void handler(int sig)
{
	pid_t pid;
	pid = wait(NULL);
	fprintf(stderr, "Got a child signal from %d\n", pid);

}



bool FileExists(char * p_filename) 
{
	struct stat64 stFileInfo;
	bool blnReturn;
	int intStat;

	intStat = stat64(p_filename,&stFileInfo);
	if(intStat == 0) 
		return true ;
	else
		return false ;
}


MPlayer::MPlayer(void)
{
	m_playing = false ;
	m_window = DNULL ;
	m_overlay = DNULL ;
	m_show_fps = false ;
	MClastvideowindow = DNULL ;
	m_osd_level = 0 ;
	m_filename = NULL ;
	m_playing = true ;
	m_cpid = -1 ;
	
	m_duration = -1 ;
	m_timescale = -1 ;
	m_loudness = -1;
	m_fps_nominal = -1 ;
	m_pausepos = 0 ;
	m_answered = false ;

}


MPlayer::~MPlayer(void)
{
	// If we have an mplayer child process running, tell it to quit.
	if ( m_cpid > 0 )
		quit() ;
	
	shutdown();

	if ( m_filename != NULL)
	{
		free(m_filename);
		m_filename = NULL ;
	}
}

bool MPlayer::shutdown(void)
{
	if ( m_overlay != DNULL)
	{
		gdk_window_destroy(m_overlay);
		m_overlay = DNULL;
	}
	if ( m_window != DNULL)
	{
		gdk_window_destroy(m_window);
		m_window = DNULL;
		MClastvideowindow = DNULL ;
	}
	
		close(m_pfd_write[WRITE]);
		close(m_pfd_read[READ]);

	// The child is gone, so we are definitely not playing any more. Without
	// this, m_playing stays true after EOF/child-death and ispaused() then
	// reports "not paused", which prevents the player ever being restarted
	// (play(false) is a no-op and the play button becomes dead).
	m_playing = false ;
	m_cpid = -1 ;
	m_duration = -1 ;
	m_timescale = -1 ;
	m_loudness = -1;
	m_fps_nominal = -1 ;
	m_pausepos = 0 ;
	m_answered = false ;
	m_osd_level = 0 ;
	
	return true;
}	
	

//// Never referenced
//static IO_handle open_fd(int4 fd, const char *mode)
//{
//	IO_handle handle = NULL;
//	FILE *fptr = fdopen(fd, mode);
//	if (fptr != NULL)
//		handle = new IO_header(fptr, NULL, 0, fd, 0);
//	return handle;
//}




bool MPlayer::launch_player(void)
{
	// create a PIPE used to WRITE to the child
	if ( pipe(m_pfd_write) != 0 )
		return false ;
	
	// create a PIPE used to READ from the child
	if ( pipe(m_pfd_read) != 0 ) 
	{
		close(m_pfd_write[READ] );
		close(m_pfd_write[WRITE] );
		return false ;
	}
		
	
	// Install a signal handler to let us know if the the child process exits...
	//signal(SIGCHLD, handler);
    
    x11::Window t_xid = x11::gdk_x11_drawable_get_xid(m_window);

	// Resolve which mplayer binary to launch. Order of preference:
	//   1. <engine dir>/Externals/mplayer-binary/mplayer - bundled with the IDE
	//   2. /usr/bin/mplayer - a system-installed copy
	//   3. "mplayer" - found via PATH lookup
	const char * t_cmd ;
	t_cmd = C_PLAYER_CMD ;
	bool t_search_path ;
	t_search_path = false ;

	// If the bundled binary is used, the child needs LD_LIBRARY_PATH to point at
	// the bundled lib directory so its private shared libraries can be found.
	char * t_env_libpath ;
	t_env_libpath = NULL ;

	char t_engine_dir[PATH_MAX];
	ssize_t t_exe_len ;
	t_exe_len = readlink("/proc/self/exe", t_engine_dir, sizeof(t_engine_dir) - 1) ;
	if ( t_exe_len > 0 )
	{
		t_engine_dir[t_exe_len] = '\0' ;
		char * t_slash ;
		t_slash = strrchr(t_engine_dir, '/') ;
		if ( t_slash != NULL )
		{
			*t_slash = '\0' ;
			char t_bundled_cmd[PATH_MAX];
			char t_bundled_libdir[PATH_MAX];
			snprintf(t_bundled_cmd, sizeof(t_bundled_cmd), "%s/Externals/mplayer-binary/mplayer", t_engine_dir) ;
			snprintf(t_bundled_libdir, sizeof(t_bundled_libdir), "%s/Externals/mplayer-binary/lib", t_engine_dir) ;

			struct stat64 t_st ;
			if ( stat64(t_bundled_cmd, &t_st) == 0 )
			{
				// Ensure the bundled binary has its executable bit set - the
				// file may have been copied without preserving permissions.
				if ( access(t_bundled_cmd, X_OK) != 0 )
				{
					fprintf(stderr, "MPlayer: bundled binary '%s' is not executable, chmod +x\n", t_bundled_cmd);
					chmod(t_bundled_cmd, t_st.st_mode | 0755) ;
				}
				if ( access(t_bundled_cmd, X_OK) == 0 )
				{
					t_cmd = t_bundled_cmd ;
					const char * t_old_ldpath ;
					t_old_ldpath = getenv("LD_LIBRARY_PATH") ;
					t_env_libpath = (char *)malloc(strlen(t_bundled_libdir) + (t_old_ldpath != NULL ? strlen(t_old_ldpath) + 1 : 0) + sizeof("LD_LIBRARY_PATH=")) ;
					sprintf(t_env_libpath, "LD_LIBRARY_PATH=%s%s%s", t_bundled_libdir, t_old_ldpath != NULL ? ":" : "", t_old_ldpath != NULL ? t_old_ldpath : "") ;
				}
			}
		}
	}

	if ( t_env_libpath == NULL && access(t_cmd, X_OK) != 0 )
	{
		t_cmd = "mplayer" ;
		t_search_path = true ;
	}

	//fprintf(stderr, "MPlayer: launching player binary '%s'\n", t_cmd);

	// Build the environment for the child *before* forking so that the child
	// only needs to exec. When using the bundled binary, LD_LIBRARY_PATH is
	// set to the bundled lib dir; otherwise the environment is unchanged.
	char ** t_child_env ;
	t_child_env = environ ;
	if ( t_env_libpath != NULL )
	{
		size_t t_count ;
		t_count = 0 ;
		while ( environ[t_count] != NULL )
			t_count++ ;
		t_child_env = (char **)malloc((t_count + 2) * sizeof(char *)) ;
		size_t t_out ;
		t_out = 0 ;
		for (size_t t_i = 0 ; t_i < t_count ; t_i++)
			if ( strncmp(environ[t_i], "LD_LIBRARY_PATH=", 16) != 0 )
				t_child_env[t_out++] = environ[t_i] ;
		t_child_env[t_out++] = t_env_libpath ;
		t_child_env[t_out] = NULL ;
	}

	m_cpid = fork() ;
	if ( m_cpid == -1 )
	{
		close(m_pfd_read[READ]);
		close(m_pfd_read[WRITE]);
		close(m_pfd_write[READ]);
		close(m_pfd_write[WRITE]);
		if ( t_child_env != environ )
			free(t_child_env) ;
		if ( t_env_libpath != NULL )
			free(t_env_libpath) ;
		return false ;
	}
	
	// If this is the child process, then remap STDIN and STDOUT.
	if ( m_cpid == 0 ) 
	{
		// Remap the childs STDIN to the READ end of the parents write pipe!
		close(m_pfd_write[WRITE]);
		close(0);
		dup(m_pfd_write[READ]);
		close(m_pfd_write[READ]); 
		
		// Remap the childs STDERR to the WRITE end of the parents read pipe!
		close(2);
		dup(m_pfd_read[WRITE]);

		// Remap the childs STDOUT to the WRITE end of the parents read pipe!
		close(m_pfd_read[READ]);
		close(1);
		dup(m_pfd_read[WRITE]);
		close(m_pfd_read[WRITE]);
		
		char t_widbuf[20];
		sprintf(t_widbuf, "%lu", t_xid);
		
		char * t_args[24];
		int t_arg ;
		t_arg = 0 ;
		t_args[t_arg++] = (char *)t_cmd ;
		// TS-2007-12-17 : Added in the ability to drop down to use the native X11 video driver if Xv is not present (i.e. no hardware
		// 					video support.
		if ( !MCXVideo )
		{
			t_args[t_arg++] = (char *)"-vo" ;
			t_args[t_arg++] = (char *)"x11" ;
			t_args[t_arg++] = (char *)"-sws" ;
			t_args[t_arg++] = (char *)"3" ;
			t_args[t_arg++] = (char *)"-zoom" ;
			t_args[t_arg++] = (char *)"-nokeepaspect" ;
		}
		// Prefer a real audio server (PulseAudio/pipewire-pulse) over raw
		// ALSA: on systems where a sound server owns the hardware, the
		// default ALSA device opens but its clock never runs, which stalls
		// the whole video at a crawl. 'null' is the last resort so the
		// picture still plays when no audio device exists at all.
		t_args[t_arg++] = (char *)"-ao" ;
		t_args[t_arg++] = (char *)"pulse,alsa,oss,null" ;
		t_args[t_arg++] = (char *)"-osdlevel" ;
		t_args[t_arg++] = (char *)"0" ;
		t_args[t_arg++] = (char *)"-noconsolecontrols" ;
		t_args[t_arg++] = (char *)"-msglevel" ;
		t_args[t_arg++] = (char *)"all=4" ;
		t_args[t_arg++] = (char *)"-nomouseinput" ;
		t_args[t_arg++] = (char *)"-quiet" ;
		t_args[t_arg++] = (char *)"-slave" ;
		t_args[t_arg++] = (char *)"-wid" ;
		t_args[t_arg++] = t_widbuf ;
		t_args[t_arg++] = (char *)m_filename ;
		t_args[t_arg] = NULL ;
		
		if ( t_search_path )
			execvp(t_cmd, t_args) ;
		else
			execve(t_cmd, t_args, t_child_env) ;
		_exit(-1);
	}
	else 
	{
		// Close the ends of the two pipe that as the parent we don't want
		close(m_pfd_write[READ]);
		close(m_pfd_read[WRITE]);
		
		if ( t_child_env != environ )
			free(t_child_env) ;
		if ( t_env_libpath != NULL )
			free(t_env_libpath) ;
	}
	
	return true;
}




bool MPlayer::init(const char * p_filename, MCStack *p_stack, MCRectangle p_rect )
{
	
	// Are we already running a movie? If we are, then stop.
	if ( m_window != DNULL && m_filename != NULL )
		quit();
	
	GdkWindow* w ;
	if ( p_stack == NULL )
		return false ;
	
	// Locate the window for the stack
	GdkWindow* stack_window = p_stack->getwindow();
	if ( stack_window == DNULL)
		return false ;
	
    GdkWindowAttr t_wa;
    t_wa.colormap = ((MCScreenDC*)MCscreen)->getcmapnative();
    t_wa.x = p_rect.x;
    t_wa.y = p_rect.y;
    t_wa.width = p_rect.width;
    t_wa.height = p_rect.height;
    t_wa.event_mask = 0;
    t_wa.wclass = GDK_INPUT_OUTPUT;
    t_wa.visual = ((MCScreenDC*)MCscreen)->getvisual();
    t_wa.window_type = GDK_WINDOW_CHILD;
    
    w = gdk_window_new(stack_window, &t_wa, GDK_WA_X|GDK_WA_Y|GDK_WA_VISUAL);
	
	if ( w == DNULL )
		return False;
	
	// Set-up our hints so that we have NO window decorations.
    gdk_window_set_decorations(w, GdkWMDecoration(0));
	
	// Ensure the newly created window stays above the stack window & map ( show )
    gdk_window_set_transient_for(w, stack_window);
    gdk_window_show_unraised(w);
	
	m_window = w ;
	MClastvideowindow = w ;
	
	if ( m_filename == NULL ) 
		m_filename = strdup(p_filename) ;
	m_player_rect = p_rect ;
	m_stack = p_stack ;

	if ( !launch_player() )
	{
		gdk_window_hide(m_window);
        gdk_window_destroy(m_window);
		m_window = DNULL;
		MClastvideowindow = DNULL ;
		return false;
	}

	// We will be playing at start by default, so mark it as such
	m_playing = true ;
	// Start the media stopped
	pause();

	if ( m_show_fps )
		create_fps_overlay() ;

	return true ;
}



void MPlayer::resize( MCRectangle p_rect)
{
	if ( m_window == DNULL)
		return ;
	
    gdk_window_move_resize(m_window, p_rect.x, p_rect.y, p_rect.width, p_rect.height);
	m_player_rect = p_rect ;
}



void MPlayer::write_command ( char * p_cmd )
{
	//fprintf(stderr, "MPlayer::write_command '%s' (window=%p)\n", p_cmd, m_window);
	if ( m_window == DNULL)
		return ;
	char *t_buffer;
	t_buffer = (char *)malloc(strlen(p_cmd) + 2);
	sprintf(t_buffer, "%s\n", p_cmd);
	write(m_pfd_write[WRITE], t_buffer, strlen(t_buffer));
	free(t_buffer);
}

char * MPlayer::read_command( char * p_ans )
{
	const char * cmd_failed = "Failed to get value of property" ;
	
	if ( m_window == DNULL)
		return NULL;
	char * t_ret ;
	t_ret = (char*)malloc(2048) ;
	
	struct pollfd t_pfd ;
	t_pfd.fd = m_pfd_read[READ] ;
	t_pfd.events = POLLIN ;
	
	// Read lines from the child until one contains the expected answer prefix.
	// Both read errors and EOF (child exited) abort the read. A total deadline
	// is applied so an unresponsive or busy mplayer can't block the engine's
	// UI thread for long (each property query is on the main loop).
	real8 t_deadline ;
	t_deadline = MCS_time() + 1.5 ;
	for(;;)
	{
		char * t_ptr ;
		t_ptr = t_ret ;
		for(;;)
		{
			if ( poll(&t_pfd, 1, 500) <= 0 || MCS_time() > t_deadline )
			{
				//fprintf(stderr, "MPlayer::read_command timeout waiting for %s\n", p_ans);
				free(t_ret) ;
				return NULL ;
			}
			char t_char ;
			if ( read(m_pfd_read[READ], &t_char, 1 ) <= 0 )
			{
				free(t_ret) ;
				return NULL ;
			}
			if ( t_char == '\n' )
				break ;
			if ( t_ptr < t_ret + 2047 )
				*t_ptr++ = t_char ;
		}
		*t_ptr = '\0' ;
		
		if ( strcasestr(t_ret, cmd_failed) != NULL)
		{
			free(t_ret) ;
			return NULL ;
		}
		
		if ( strstr(t_ret, p_ans) != NULL)
		{
			memmove(t_ret, t_ret + strlen(p_ans), strlen(t_ret + strlen(p_ans)) + 1) ;
			//fprintf(stderr, "MPlayer::read_command got '%s' for %s\n", t_ret, p_ans);
			return t_ret ;
		}
	}
}




// Observes the child's real pause state by sampling the playback position:
// a command-paused mplayer only advances one frame per pausing_keep query,
// while a playing one advances in wall-clock time. Neither get_property
// "pause" nor pausing_keep_force queuing are reliable on this build, but
// the stepping signature is unambiguous.
// Returns 1 = playing, 0 = paused, -1 = child not answering (still
// initialising or dead). r_pos receives the last position seen, in seconds.
int MPlayer::observed_state(double *r_pos)
{
	if ( m_window == DNULL || m_cpid <= 0 )
		return -1 ;

	real8 t1, t2 ;
	t1 = MCS_time() ;
	write_command((char*)"pausing_keep get_property time_pos") ;
	char *t_r1 ;
	t_r1 = read_command((char*)"ANS_time_pos=") ;
	if ( t_r1 == NULL )
		return -1 ;
	double t_pos1 ;
	t_pos1 = atof(t_r1) ;
	free(t_r1) ;

	// Guarantee a wall-clock gap between samples, otherwise a paused child
	// (which steps one frame per query) is indistinguishable from playing.
	usleep(250000) ;

	write_command((char*)"pausing_keep get_property time_pos") ;
	char *t_r2 ;
	t_r2 = read_command((char*)"ANS_time_pos=") ;
	t2 = MCS_time() ;
	if ( t_r2 == NULL )
		return -1 ;
	double t_pos2 ;
	t_pos2 = atof(t_r2) ;
	free(t_r2) ;

	m_answered = true ;

	if ( r_pos != NULL )
		*r_pos = t_pos2 ;

	real8 t_wall ;
	t_wall = t2 - t1 ;
	if ( t_wall <= 0 )
		t_wall = 0.001 ;
	// Paused: only the queries themselves advance the position (one frame
	// each, ~0.033s). Playing: it tracks wall time (~0.25s+ here).
	return (t_pos2 - t_pos1) > 0.1 ? 1 : 0 ;
}


void MPlayer::play ( bool p_play )
{
	//fprintf(stderr, "MPlayer::play(%d) m_window=%p m_playing=%d m_cpid=%d\n", p_play, m_window, m_playing, m_cpid);
	// If the child has exited but shutdown hasn't been noticed yet (e.g.
	// play pressed right at EOF), clear the window so we fall into the
	// re-init path below.
	if ( m_window != DNULL && m_cpid > 0 )
	{
		int t_status ;
		if ( waitpid(m_cpid, &t_status, WNOHANG) != 0 )
			shutdown() ;
	}

	if ( m_window != DNULL)
	{
		if ( m_playing != p_play )
		{
			// This mplayer build only supports the 'pause' *toggle* slave
			// command ('set_property pause' is rejected), and a toggle sent
			// while it is still starting up can be dropped - leaving
			// m_playing inverted relative to the child, after which a paused
			// mplayer gets frame-stepped one frame per pausing_keep query
			// (the choppy ~9fps playback bug).
			// So never toggle blind: observe the real state first and only
			// send 'pause' when it provably differs from what we want.
			double t_lastpos ;
			t_lastpos = -1 ;
			for (int t_attempt = 0 ; t_attempt < 4 ; t_attempt++)
			{
				int t_state ;
				t_state = observed_state(&t_lastpos) ;
				if ( t_state == -1 )
				{
					// Not answering: either still initialising, or wedged.
					// If it has answered before this is a wedge - kill it
					// and drop the window so play() can re-init.
					int t_status ;
					if ( waitpid(m_cpid, &t_status, WNOHANG) != 0 ||
						 (m_answered && t_attempt == 2) )
					{
						if ( m_answered )
						{
							kill(m_cpid, SIGKILL) ;
							waitpid(m_cpid, &t_status, 0) ;
						}
						shutdown() ;
						break ;
					}
					continue ;
				}
				if ( (t_state == 1) == p_play )
					break ;		// already in the desired state
				write_command((char*)"pause") ;
				// Let the toggle settle - the resume path re-inits audio
				// and briefly advances little, which would misread as
				// paused if observed immediately.
				usleep(300000) ;
			}
			m_playing = p_play ;
			if ( !m_playing && t_lastpos >= 0 )
				m_pausepos = (uint4)(t_lastpos * 1000.0) ;
		}
	}
	else
		// if we don't have a window, but do have a filename then repeat play this movie.
		// Additionally, we will only re-start the player if we want to play (p_play==true). In the case that p_play==false
		// then we want to stop playing, so don't re-initialize the movie.
	if (( m_filename != NULL ) && ( p_play ))
	{
		init(m_filename, m_stack, m_player_rect);
		play(p_play);
	}

}


void MPlayer::play ( void )
{
	play(true);
}

void MPlayer::pause ( void )
{
	play(false);
}


void MPlayer::seek ( int4 p_amount ) 
{
	char buffer[1024] ;
	sprintf(buffer, "pausing_keep seek %d 0", p_amount);
	write_command ( buffer );
	if ( !m_playing && m_cpid > 0 )
		m_pausepos += p_amount * 1000 ;
}

void MPlayer::seek(void)
{
	write_command("frame_step");
}

void MPlayer::setcurtime(uint4 p_time)
{
	// p_time is in movie time units (m_timescale units per second); mplayer's
	// absolute seek takes seconds.
	uint4 t_scale ;
	t_scale = gettimescale() ;
	double t_secs ;
	t_secs = t_scale > 0 ? (double)p_time / (double)t_scale : (double)p_time ;
	char buffer[1024] ;
	sprintf(buffer, "pausing_keep seek %f 2", t_secs);
	write_command ( buffer );
	// A pausing_keep seek executes (and renders the frame) even while the
	// child is paused; track the target so the playhead follows it.
	if ( !m_playing && m_cpid > 0 )
		m_pausepos = p_time ;
}

void MPlayer::osd ( uint4 p_level = 0 )
{
	char buffer[1024] ;
	sprintf(buffer, "pausing_keep osd %d", p_level );
	write_command ( buffer );
}

void MPlayer::osd(void)
{
	write_command("pausing_keep osd");
}

void MPlayer::quit(void)
{
	if ( m_cpid > -1 && m_window != DNULL ) 
	{
		int t_status ;
		write_command("quit");
		// Wait for the child to quit, but don't block forever: if it hasn't
		// exited within a couple of seconds, kill it.
		for (int t_i = 0 ; t_i < 50 ; t_i++)
		{
			if ( waitpid(m_cpid, &t_status, WNOHANG) != 0 )
				break ;
			usleep(40000);
		}
		if ( waitpid(m_cpid, &t_status, WNOHANG) == 0 )
		{
			kill(m_cpid, SIGKILL);
			waitpid(m_cpid, &t_status, 0) ;
		}
		shutdown();
		m_window = DNULL ; 
		MClastvideowindow = DNULL ;
		if ( m_filename != NULL)
		{
			delete m_filename ;
			m_filename = NULL ;
		}

	}
} 


void MPlayer::set_property ( char * p_prop, char * p_value ) 
{
	char t_buffer[1024] ;
	sprintf(t_buffer, "pausing_keep set_property %s %s", p_prop, p_value ) ;
	write_command( t_buffer ) ;
}


char * MPlayer::get_property ( char * p_prop )
{
	if ( m_window == DNULL )
		// No running player: return NULL rather than a bogus "-1" string,
		// which callers would parse as a huge/garbage value.
		return NULL ;

	if ( !m_playing && m_cpid > 0 )
		// The child is command-paused: queries would frame-step it one frame
		// each (and pausing_keep_force ones queue silently). Answer from the
		// cached state instead; callers keep their last values.
		return NULL ;
		
	char t_response[1024] ;
	char t_question[1024];
	sprintf(t_question, "pausing_keep get_property %s", p_prop);
	sprintf(t_response, "ANS_%s=", p_prop);
	write_command(t_question);
	return (read_command(t_response));
}


uint4 MPlayer::getduration(void)
{
	// -1 doubles as the "unknown" sentinel (MAXUINT4); a failed query leaves
	// it set so we retry on the next call instead of caching 0 forever.
	if ( m_duration == -1 )
	{
		char * t_ret ;
		// "length" is the movie length in seconds; movie time units are ms.
		t_ret = get_property("length") ;
		if ( t_ret != NULL && atof(t_ret) > 0 )
 			m_duration = (uint4)(atof(t_ret) * 1000.0);
	}
	return m_duration == -1 ? 0 : m_duration ;
}


uint4 MPlayer::getcurrenttime(void)
{
	if ( !m_playing && m_cpid > 0 )
		// Paused: report the position captured at pause time so the playhead
		// (and FPS sampler) sees a steady value rather than a frame-stepping
		// query against a stopped child.
		return m_pausepos ;

	char * t_ret ;
	// "time_pos" is the playback position in seconds; report in ms.
	t_ret = get_property("time_pos") ;
	if ( t_ret != NULL )
 		return (uint4)(atof(t_ret) * 1000.0);
	else 
		return 0 ;
	
}


uint4 MPlayer::gettimescale(void)
{
	// Movie time units are milliseconds on this backend (1000 units/sec).
	// Previously this faked a timescale from byte position vs. length, which
	// made the reported position diverge badly from real time on VBR files.
	m_timescale = 1000 ;
	return m_timescale ;
}


real8 MPlayer::getfps(void)
{
	// The clip's nominal frame rate, used to scale the measured position
	// advancement into a rendered-frames-per-second figure for the overlay.
	// A failed query keeps the -1 sentinel so we retry next time rather than
	// caching 0 forever (e.g. if queried while a restarted mplayer is still
	// initialising).
	if ( m_fps_nominal <= 0 )
	{
		char * t_ret ;
		t_ret = get_property("fps") ;
		if ( t_ret != NULL && atof(t_ret) > 0 )
			m_fps_nominal = atof(t_ret) ;
	}
	return m_fps_nominal > 0 ? m_fps_nominal : 0 ;
}


void MPlayer::setspeed(double p_speed)
{
	char t_buffer[100];
	sprintf(t_buffer, "%f", p_speed);
	set_property("speed", t_buffer);
}

void MPlayer::setlooping(bool p_loop)
{
	// The mplayer slave property is "loop" (0 = loop forever, -1 = off);
	// "looping" is not a valid property and is silently rejected.
	set_property("loop", (char*)(p_loop ? "0" : "-1") ) ;
}	

void MPlayer::setloudness(uint4 p_volume )
{
	char t_buffer[4] ;
	sprintf(t_buffer,"%d", p_volume);
	set_property("volume", t_buffer);
}

uint4 MPlayer::getloudness(void)
{
	if ( m_loudness == -1 )
	{
		char * t_ret ;
		t_ret = get_property("volume") ;
		if ( t_ret != NULL)
			m_loudness = atoi(t_ret);
	}
	return m_loudness == -1 ? 0 : m_loudness ;

}


#define MPLAYER_FPS_W 72
#define MPLAYER_FPS_H 15


void MPlayer::create_fps_overlay(void)
{
	// The FPS readout must live in its own child window of the stack: the
	// video occupies m_window, which is an opaque sibling that would cover
	// anything drawn into the card beneath it.
	if ( m_overlay != DNULL || m_window == DNULL )
		return ;

	// The overlay is a child of the video window itself: children always
	// render above their parent, so no raise is needed, and it tracks the
	// video window's position automatically.
	GdkWindowAttr t_wa;
	memset(&t_wa, 0, sizeof(t_wa));
	t_wa.colormap = ((MCScreenDC*)MCscreen)->getcmapnative();
	t_wa.x = 4 ;
	t_wa.y = 4 ;
	t_wa.width = MPLAYER_FPS_W ;
	t_wa.height = MPLAYER_FPS_H ;
	t_wa.event_mask = 0 ;
	t_wa.wclass = GDK_INPUT_OUTPUT ;
	t_wa.visual = ((MCScreenDC*)MCscreen)->getvisual();
	t_wa.window_type = GDK_WINDOW_CHILD ;

	m_overlay = gdk_window_new(m_window, &t_wa, GDK_WA_X|GDK_WA_Y|GDK_WA_VISUAL) ;
	//fprintf(stderr, "MPlayer::create_fps_overlay: overlay=%p xid=0x%lx parent-xid=0x%lx\n",
	//	m_overlay, m_overlay ? (unsigned long)x11::gdk_x11_drawable_get_xid(m_overlay) : 0,
	//	(unsigned long)x11::gdk_x11_drawable_get_xid(m_window));
	if ( m_overlay != DNULL )
	{
		// Siblings stack above the video window once raised.
		gdk_window_show_unraised(m_overlay);
		gdk_window_raise(m_overlay);

		// Start fully clipped away: the window becomes visible only where
		// overlay_fps() draws text pixels.
		GdkPixmap * t_empty ;
		t_empty = gdk_pixmap_new((GdkDrawable*)m_overlay, MPLAYER_FPS_W, MPLAYER_FPS_H, 1) ;
		if ( t_empty != NULL )
		{
			// Depth-1 pixmap: foreground must be set by explicit pixel value.
			GdkGCValues t_gcv ;
			memset(&t_gcv, 0, sizeof(t_gcv)) ;
			t_gcv.foreground.pixel = 0 ;
			GdkGC * t_gc ;
			t_gc = gdk_gc_new_with_values((GdkDrawable*)t_empty, &t_gcv, GDK_GC_FOREGROUND) ;
			gdk_draw_rectangle((GdkDrawable*)t_empty, t_gc, TRUE, 0, 0, MPLAYER_FPS_W, MPLAYER_FPS_H) ;
			gdk_window_shape_combine_mask(m_overlay, (GdkBitmap*)t_empty, 0, 0) ;
			g_object_unref(t_gc) ;
			g_object_unref(t_empty) ;
		}
	}
}


void MPlayer::set_showfps(bool p_show)
{
	m_show_fps = p_show ;
	if ( p_show )
		create_fps_overlay() ;
	else if ( m_overlay != DNULL )
	{
		gdk_window_destroy(m_overlay);
		m_overlay = DNULL ;
	}
}


void MPlayer::overlay_fps(uint2 p_fps)
{
	//fprintf(stderr, "MPlayer::overlay_fps: fps=%u overlay=%p\n", p_fps, m_overlay);
	if ( m_overlay == DNULL )
		return ;

	// Draw state is tied to the overlay window: a new window (e.g. after the
	// player restarts at EOF) invalidates the GCs and mask, so rebuild them
	// whenever the window changes.
	static GdkWindow * s_bound_win = NULL ;
	static GdkFont * s_font = NULL ;
	static GdkGC * s_fg_gc = NULL ;
	static GdkPixmap * s_mask = NULL ;
	static GdkGC * s_mask_clear = NULL ;
	static GdkGC * s_mask_text = NULL ;
	if ( s_font == NULL )
	{
		s_font = gdk_font_load("fixed") ;
		//fprintf(stderr, "MPlayer::overlay_fps: font=%p\n", s_font);
		if ( s_font == NULL )
			return ;
	}
	if ( s_bound_win != m_overlay )
	{
		if ( s_fg_gc != NULL )
			g_object_unref(s_fg_gc) ;
		if ( s_mask != NULL )
			g_object_unref(s_mask) ;
		if ( s_mask_clear != NULL )
			g_object_unref(s_mask_clear) ;
		if ( s_mask_text != NULL )
			g_object_unref(s_mask_text) ;

		s_fg_gc = gdk_gc_new(m_overlay) ;
		GdkColor t_color ;
		t_color.red = 0 ; t_color.green = 0xffff ; t_color.blue = 0xffff ;
		gdk_gc_set_rgb_fg_color(s_fg_gc, &t_color) ;

		s_mask = gdk_pixmap_new((GdkDrawable*)m_overlay, MPLAYER_FPS_W, MPLAYER_FPS_H, 1) ;
		// A depth-1 pixmap has no colormap, so color-based GC setup can't
		// allocate pixels; set the foreground pixel explicitly instead.
		GdkGCValues t_gcv ;
		memset(&t_gcv, 0, sizeof(t_gcv)) ;
		t_gcv.foreground.pixel = 0 ;
		s_mask_clear = gdk_gc_new_with_values((GdkDrawable*)s_mask, &t_gcv, GDK_GC_FOREGROUND) ;
		t_gcv.foreground.pixel = 1 ;
		s_mask_text = gdk_gc_new_with_values((GdkDrawable*)s_mask, &t_gcv, GDK_GC_FOREGROUND) ;
		s_bound_win = m_overlay ;
	}

	char t_text[16] ;
	snprintf(t_text, sizeof(t_text), "FPS: %u", p_fps) ;

	// Clip the overlay window to the text pixels themselves, then draw the
	// text - the video shows through everywhere else and clicks pass through.
	gdk_draw_rectangle((GdkDrawable*)s_mask, s_mask_clear, TRUE, 0, 0, MPLAYER_FPS_W, MPLAYER_FPS_H) ;
	gdk_draw_text((GdkDrawable*)s_mask, s_font, s_mask_text, 4, 11, t_text, strlen(t_text)) ;
	gdk_window_shape_combine_mask(m_overlay, (GdkBitmap*)s_mask, 0, 0) ;
	gdk_draw_text(m_overlay, s_font, s_fg_gc, 4, 11, t_text, strlen(t_text)) ;
}
