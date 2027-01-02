#!/usr/bin/perl -w
#
# VIT - Visual Interactive Taskwarrior
#
# %BUILD%
#
# Copyright 2012 - 2013, Steve Rader
# Copyright 2013 - 2018, Scott Kostyshak

use strict;

# The modules a perl may not have: say which and how to get them, before the
# use lines below would stop with Perl's own message
BEGIN {
  my @missing = grep { ! eval "require $_; 1" } qw(Curses Try::Tiny Text::CharWidth);
  if ( @missing ) {
    print STDERR "vit: needs the Perl module(s) @missing\n",
      "  Debian/Ubuntu: sudo apt install libcurses-perl libtry-tiny-perl libtext-charwidth-perl\n",
      "  elsewhere: cpan @missing\n";
    exit 1;
  }
}

use Curses;
use Time::HiRes qw(usleep);
use Try::Tiny;
use utf8;
use POSIX qw(setlocale LC_CTYPE WIFSIGNALED WIFEXITED WEXITSTATUS);
use I18N::Langinfo qw(langinfo CODESET);
use Encode;
use Text::CharWidth qw(mbswidth);
use Text::ParseWords qw(shellwords);
use Time::Local qw(timelocal);
use File::Temp ();
use File::Path qw(make_path);

# Clean up terminal on a Perl error or warning. This makes it more clear what
# the error or warning message is and it leaves the terminal in a usable state.
$SIG{HUP} = sub { &error_exit("Received signal HUP"); };
$SIG{INT} = sub { &error_exit("Received signal INT"); };
$SIG{PIPE} = sub { &error_exit("Received signal PIPE"); };
$SIG{TERM} = sub { &error_exit("Received signal TERM"); };
$SIG{__DIE__} = sub { &error_exit(@_); };
# Exit even on Perl warning
$SIG{__WARN__} = sub { &error_exit("(converted from warning) "."@_"); };

# task and clear are found on PATH; every task call goes through exec.pl
our $task = 'task';
our $clear = 'clear';
our $task_timeout = 15;  # seconds, for every captured task call
our $spool_dir;          # TW_SPOOL_DIR, made on the first write (exec.pl)
our $timeout_bin = &on_path('timeout');

our $cli_args = '';
our $audit = 0;
our $audit_file;         # -audit: $XDG_RUNTIME_DIR/vit/vit_audit.log (args.pl)
our @colors2pair;
our $convergence = '';
our $current_command = 'unknown';
our $cursor_position = 'unknown';
our $default_command = 'next';
our $display_start_idx = 0;
our $error_delay = 500000;
our $error_msg = '';
our $flash_convergence = 0;
our $flash_delay = 80000;
our $header_win;
our $header_attrs;
our $input_mode = 'cmd';
our $num_projects = 0;
our $num_tasks = 0;
our $feedback_msg = '';
our @parsed_tokens = ();
our @parsed_colors_fg = ();
our @parsed_colors_bg = ();
our @parsed_attrs = ();
our $prev_display_start_idx;
our $prev_ch = '';
our $prev_command = 'next';
our $filter = '';         # f's filter: kept through report changes until f clears it
our $prev_filter = '';    # restored with $prev_command when a read finds no matches
our $prev_convergence = '';
our $prev_task_selected_idx;
our @project_types = ();
our @tag_types = ();
our $prompt_win;
our $refresh_needed = 0;
our $reread_needed = 0;
our $report_read_cols = 0;    # the width the report was read for
our $shown_view = '';         # the context, filter and command the report on screen came from
our $report_descr = 'unknown';
our $report_win;
our @report_header_tokens = ();
our $report_total;
our %no_id_uuid;
our @report_header_colors_fg = ();
our @report_header_colors_bg = ();
our @report_header_attrs = ();
our @report_tokens = ();
our @report_lines = ();
our @report_types = ();
our @report_colors_fg = ();
our @report_colors_bg = ();
our @report_attrs = ();
our @report2taskid = ();
our @report2uuid = ();
our @help_lines = ();
our @priority_values = ();
our $context_name = '';    # rc.context at the last read (the header shows it)  # uda.priority.values, read at start (env.pl)   # each line's task, by UUID: writes use it (IDs shift)
our $search_direction = 1;
our $search_pat = undef;
our $selection_attrs = '';
our %marked = ();          # multi-select: marked tasks by UUID (space); cleared after a command uses them
our $marked_attrs = '';
our $nice = 0;             # nice dates and times on (nice.pl): the taskrc's nicedates=, the vitrc, Ctrl-N
our %nice_cfg = ();        # the taskrc's nicedates and nice.* settings
our $nice_width;           # the date columns' width, from the formats (nice_dateformat)
our @nice_months = qw(January February March April May June July August September
                     October November December);
our @nice_days = qw(Sunday Monday Tuesday Wednesday Thursday Friday Saturday);
our $mark_anchor;          # the last task marked or unmarked, by UUID: V and shift-click mark from it
our $gutter_win;           # screen column 0 beside the report: '*' on a marked line
our @taskid2report = ();
our $tasks_completed = 0;
our $tasks_pending = 0;
our $task_selected_idx = 0;
our $titlebar = 0;
our $version = '%VERSION%';
our $REPORT_LINES;
our $REPORT_COLS;

our $COLOR_HEADER = 1;
our $COLOR_REPORT_HEADER = 2;
our $COLOR_SELECTION = 3;
our $COLOR_EMPTY_LINE = 4;
our $COLOR_ERRORS = 5;
our $COLOR_MARKED = 6;
our $next_color_pair = 7;

our %shortcuts;
our $cur_pos;
our %histories;

# are we in a "try" block? If so, quick return from END block
our $during_try = 0;

# vitrc settings
my $burndown = "no";
my $confirmation = 1;
my $nowait = undef;
my $mouse = 1;
our $touch = defined $ENV{'TERMUX_VERSION'};   # a phone: taps, timed by vit (mouse.pl)
our $tap_time = 0.5;          # seconds between the two taps of a double one
our ($tap_idx, $tap_at);      # the last tap: its line in the report, and when
our $tap_down = 0;            # a press whose release hasn't come yet
our $tap_open = 0;            # a double tap, not yet released
my $nicedates_vitrc;       # set nicedates=yes|no: overrides the taskrc's nicedates=

require 'args.pl';
require 'cmdline.pl';
require 'cmds.pl';
require 'color.pl';
require 'exec.pl';
require 'curses.pl';
require 'draw.pl';
require 'env.pl';
require 'getch.pl';
require 'misc.pl';
require 'mouse.pl';
require 'nice.pl';
require 'prompt.pl';
require 'read.pl';
require 'screen.pl';
require 'search.pl';

###################################################################
## main...

&parse_args();
&parse_vitrc();
&init_shell_env();
&init_curses('init');
&init_task_env();
&read_report('init');
&draw_screen();
&getch_loop();
&clean_exit();
