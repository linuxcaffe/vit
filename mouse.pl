#------------------------------------------------------------------
# The mouse (on unless the vitrc says "set mouse=no"): a click selects the line
# under it, a double-click shows the task's info (Enter), ctrl-click or a right
# click marks or unmarks the task, shift-click marks a range (V), the wheel
# moves the selection three lines. Clicks inside a prompt are dropped
# (prompt_getch). ncurses gives the mouse back to the terminal while vit is
# suspended (shell_exec) and takes it again on return.
#
# Taps ($touch: in Termux). ncurses only takes a press and release within 1/6 s for a click, and
# two of those as close for a double one. That suits a mouse, but a finger is slower, and
# what's missed is dropped. So there vit asks for the plain presses and releases, and times them
# itself (a release alone is a tap too: Termux sends both at once, and ncurses may drop the
# press): a second press within $tap_time seconds, on the same line or the next one up or
# down, means the first one's task.

# init_mouse -- from init_curses
sub init_mouse {
  return if ! $mouse;
  my $old = 0;
  mouseinterval(0) if $touch;
  mousemask(( $touch ? BUTTON1_PRESSED | BUTTON1_RELEASED | BUTTON3_PRESSED
                     : BUTTON1_CLICKED | BUTTON1_DOUBLE_CLICKED | BUTTON3_CLICKED )
            | BUTTON4_PRESSED | &button5_pressed(), $old);
}

# Curses.pm has no BUTTON5_PRESSED: one button's bits on from button 4's
# (5 bits a button in ncurses 6's mouse ABI, 6 in the old one)
sub button5_pressed {
  return BUTTON4_PRESSED * ( BUTTON2_PRESSED / BUTTON1_PRESSED );
}

# mouse_event -- a KEY_MOUSE from the report window's getch
sub mouse_event {
  my $ev = '';
  return if getmouse($ev) == ERR;
  my (undef, $x, $y, undef, $b) = unpack('s x2 i3 L', $ev);
  &audit("Mouse: x=$x y=$y buttons=" . sprintf('%#x', $b));
  if ( $b & BUTTON4_PRESSED ) { &move_selection(-3); return; }
  if ( $b & &button5_pressed() ) { &move_selection(3); return; }
  if ( $touch && $b & BUTTON1_RELEASED ) {
    my $whole = ! $tap_down;
    $tap_down = 0;
    if ( ! $whole ) { &tap_released(); return; }
    $b = $b & ~BUTTON1_RELEASED | BUTTON1_PRESSED;
    &mouse_press($b, $y);
    &tap_released();
    return;
  }
  $tap_down = $b & BUTTON1_PRESSED if $touch;
  &mouse_press($b, $y);
}

# mouse_press BUTTONS, ROW -- a click, or a tap's press, on the screen's line ROW
sub mouse_press {
  my ($b, $y) = @_;
  my ($top, $left);
  $report_win->getbegyx($top, $left);
  my $line = $y - $top;
  return if $line < 0 || $line >= $REPORT_LINES;
  my $i = $display_start_idx + $line;
  return if $touch && &second_tap($b, $i);
  return if $i > $#report_tokens;
  $task_selected_idx = $i;
  $refresh_needed = 1;
  if ( $b & BUTTON1_DOUBLE_CLICKED ) {
    &task_show_info();
  } elsif ( $b & ( BUTTON3_CLICKED | BUTTON3_PRESSED ) || $b & BUTTON_CTRL ) {
    &toggle_mark_here();
  } elsif ( $b & BUTTON_SHIFT ) {
    &mark_range();
  }
}

# tap_released -- the info opens here, at the second tap's
# release, or the pager would read that as keys
sub tap_released {
  my $open = $tap_open;
  $tap_open = 0;
  &task_show_info() if $open;
}

# second_tap BUTTONS, LINE -- true when this press makes a double tap with the one before
sub second_tap {
  my ($b, $i) = @_;
  my $plain = $b & BUTTON1_PRESSED && ! ( $b & ( BUTTON_CTRL | BUTTON_SHIFT ) );
  my $now = Time::HiRes::time();
  $tap_open = $plain && defined $tap_idx && $now - $tap_at <= $tap_time
              && $tap_idx == $task_selected_idx && abs($i - $tap_idx) <= 1;
  ($tap_idx, $tap_at) = $plain && ! $tap_open && $i <= $#report_tokens ? ($i, $now) : ();
  return $tap_open;
}

# move_selection N -- N lines down (up when negative), stopping at the ends;
# the screen scrolls to keep the selection on it
sub move_selection {
  my ($n) = @_;
  return if $#report_tokens < 0;
  my $i = $task_selected_idx + $n;
  $i = 0 if $i < 0;
  $i = $#report_tokens if $i > $#report_tokens;
  $task_selected_idx = $i;
  if ( $i < $display_start_idx ) {
    $display_start_idx = $i;
  } elsif ( $i >= $display_start_idx + $REPORT_LINES ) {
    $display_start_idx = $i - $REPORT_LINES + 1;
  }
  $refresh_needed = 1;
}

return 1;
