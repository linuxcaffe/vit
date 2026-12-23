# Copyright 2012 - 2013, Steve Rader
# Copyright 2013 - 2018, Scott Kostyshak

# put WIN, ROW, COL, TEXT -- draw TEXT. curses' addstr sends a character beyond
# Latin-1 as its raw bytes; addstring draws it, given characters, not bytes
sub put {
  my ($win,$row,$col,$str) = @_;
  utf8::decode($str) if ! utf8::is_utf8($str);
  $win->addstring($row, $col, $str);
}

#------------------------------------------------------------------

# draw_header_line ROW, LEFT, RIGHT -- and the row's middle (header_mid):
# centred, else just after LEFT, cut to what fits before RIGHT
sub draw_header_line {
  my ($row,$lhs,$rhs) = @_;
  my $mid = &header_mid($row);
  my $str = ' ' x $COLS;
  &put($header_win, $row, 0, $str);
  &put($header_win, $row, 0, $lhs);
  &put($header_win, $row, $COLS - length($rhs), $rhs);
  if ( $mid ne '' ) {
    my $lo = length($lhs) + 2;
    my $hi = $COLS - length($rhs) - 2;
    my $x = int(($COLS - length($mid)) / 2);
    $x = $lo if $x < $lo;
    $mid = substr($mid, 0, $hi - $x) if $x + length($mid) > $hi;
    &put($header_win, $row, $x, $mid) if $hi - $x > 0 && $mid ne '';
  }
  $header_win->refresh();
}

sub header_mid {
  my ($row) = @_;
  return "vit v$version" if $row == 0;
  return "filter: $filter" if $row == 1 && $filter ne '';
  return '';
}

#------------------------------------------------------------------

sub draw_prompt_line {
  my ($lhs) = @_;
  &put($prompt_win, 0, 0, $lhs);
  $prompt_win->clrtoeol();
  &put($prompt_win, 0, $COLS - length($cursor_position) - 1, $cursor_position);
  $prompt_win->refresh();
}

#------------------------------------------------------------------

sub draw_prompt {
  my ($lhs) = @_;
  &put($prompt_win, 0, 0, $lhs);
  $prompt_win->clrtoeol();
  $cur_pos = length($lhs);
  $prompt_win->refresh();
}

#------------------------------------------------------------------

sub draw_prompt_cur {
  my ($lhs) = @_;
  &put($prompt_win, 0, 0, $lhs);
  $prompt_win->clrtoeol();
  # the next line calculates the terminal column from the
  # current position in the prompt string; this calculation
  # is *not* the identity if there are characters that
  # occupy more than 1 terminal column (e.g., CJK characters)
  my $terminal_pos = mbswidth(substr($lhs, 0, $cur_pos));
  $prompt_win->move(0, $terminal_pos);
  $prompt_win->refresh();
}

#------------------------------------------------------------------

sub draw_error_msg {
  beep();
  &audit("ERROR $error_msg");
  &put($prompt_win, 0, 0, ' ');
  $prompt_win->clrtoeol();
  $prompt_win->attron(COLOR_PAIR($COLOR_ERRORS));
  $prompt_win->attron(A_BOLD);
  &put($prompt_win, 0, 0, $error_msg);
  $prompt_win->attroff(A_BOLD);
  $prompt_win->attroff(COLOR_PAIR($COLOR_ERRORS));
  &put($prompt_win, 0, $COLS - length($cursor_position) - 1, $cursor_position);
  $prompt_win->refresh();
}

#------------------------------------------------------------------

sub draw_feedback_msg {
  my $len = length($feedback_msg);
  my $start = ($COLS/2) - ($len/2) - 3;
  &put($prompt_win, 0, 0, ' ');
  $prompt_win->clrtoeol();
  &put($prompt_win, 0, $start, $feedback_msg);
  &put($prompt_win, 0, $COLS - length($cursor_position) - 1, $cursor_position);
  $prompt_win->refresh();
}

#------------------------------------------------------------------

sub row_style {
  my ($i,$t) = @_;
  return join('/', map { $_ // '' } $report_colors_fg[$i][$t], $report_colors_bg[$i][$t], $report_attrs[$i][$t]);
}

#------------------------------------------------------------------

sub draw_report_line {
  my ($i,$line,$mode) = @_;
  my ($x, $t, $cp, $str);
  $x = 0;
  # the cursor line in color.vit.selection, a marked line in color.vit.marked,
  # any other line in the report's own colours
  my $sel = ( $mode eq 'with-selection' && $i == $task_selected_idx );
  my $mark = ( ! $sel && &is_marked($i) );
  my ($fixed_cp, $fixed_attrs) = $sel  ? ($COLOR_SELECTION, $selection_attrs)
                               : $mark ? ($COLOR_MARKED, $marked_attrs)
                               :         (undef, '');
  if ( defined $fixed_cp ) {
    $report_win->attron(COLOR_PAIR($fixed_cp));
    &set_attron($report_win,$fixed_attrs);
  }
  for $t (0 .. $#{ $report_tokens[$i] } ) {
    if ( ! defined $fixed_cp ) {
      my $fg = $report_colors_fg[$i][$t];
      my $bg = $report_colors_bg[$i][$t];
      $cp = &get_color_pair($fg,$bg);
      $report_win->attron(COLOR_PAIR($cp));
    }
    #if ( $t == 0 ) { debug("DRAW tok=$line.$t cp=$cp \"$report_tokens[$i][$t]\""); }
    &set_attron($report_win,$report_attrs[$i][$t]);
    my $tok = $report_tokens[$i][$t];
    &put($report_win, $line,$x,$tok);
    &set_attroff($report_win,$report_attrs[$i][$t]);
    if ( ! defined $fixed_cp ) {
      $report_win->attroff(COLOR_PAIR($cp));
    }
    $x += mbswidth($tok);
  }
  my $repeat_count=($REPORT_COLS - $x);
  if ( $repeat_count < 0 ) {
    # FIXME
    # I added this "if" block when VIT exited with a Perl warning that
    # "VIT fatal error: (converted from warning) Negative repeat count does
    # nothing..."
    # Note that warnings are (purposefully) converted to errors because of
    # using "strict'. There is likely a bug in the algorithm as I'm guessing
    # the original author of this code never intended for the value to be
    # negative. I do not think this is a serious bug, and thus I leave this
    # note as a reminder for if someone takes an in-depth look at the algorithm
    # or decides for other reasons that a refactoring is needed. I can only
    # reproduce this issue with a private dataset and unfortunately it is not
    # the normal case for bugs where one can whittle the dataset down and
    # easily anonymize it. I will keep the dataset to test in the future in
    # case a fix is proposed. The tar where will I keep my private
    # reproduceable dataset is named "vit_negative_repeat.tar.gz".
    # There are other similar situations in the code. To see the FIXMEs that
    # are associated with them, do "git grep bd4a905c".
    # scott k, 2016-05-15
    $repeat_count = 0;
  }
  $str = ' ' x $repeat_count;
  # The rest of the row goes on in the row's own style, the one most of it has:
  # its last word may have a colour of its own (clog's rules, through tw)
  my %width;
  $width{ &row_style($i,$_) } += mbswidth($report_tokens[$i][$_]) for 0 .. $#{ $report_tokens[$i] };
  my ($t_row) = sort { $width{ &row_style($i,$b) } <=> $width{ &row_style($i,$a) } || $b <=> $a }
                0 .. $#{ $report_tokens[$i] };
  if ( ! defined $fixed_cp ) {
    $cp = &get_color_pair($report_colors_fg[$i][$t_row],$report_colors_bg[$i][$t_row]);
    $report_win->attron(COLOR_PAIR($cp));
  }
  &set_attron($report_win,$report_attrs[$i][$t_row]);
  &put($report_win, $line,$x,$str);
  &set_attroff($report_win,$report_attrs[$i][$t_row]);
  if ( defined $fixed_cp ) {
    $report_win->attroff(COLOR_PAIR($fixed_cp));
    &set_attroff($report_win,$fixed_attrs);
  } else {
    $report_win->attroff(COLOR_PAIR($cp));
  }
}

#------------------------------------------------------------------

sub flash_current_task {
  my ($x, $t, $cp, $str);
  my $i = $task_selected_idx;
  my $line = $task_selected_idx - $display_start_idx;

  &draw_report_line($i,$line,'without-selection');
  $report_win->refresh();
  usleep($flash_delay);

  &put($report_win, $line,0,' ');
  $report_win->clrtoeol();
  $report_win->refresh();
  usleep($flash_delay);

  &draw_report_line($i,$line,'without-selection');
  $report_win->refresh();
  usleep($flash_delay);

  &put($report_win, $line,0,' ');
  $report_win->clrtoeol();
  $report_win->refresh();
  usleep($flash_delay);

  &draw_report_line($i,$line,'without-selection');
  $report_win->refresh();
  usleep($flash_delay);
}

#------------------------------------------------------------------

sub flash_convergence {
  $header_win->attron(COLOR_PAIR($COLOR_HEADER));
  &set_attron($header_win,$header_attrs);
  &draw_header_line(1,'',"$tasks_completed tasks completed");
  usleep($flash_delay);
  &draw_header_line(1,$convergence,"$tasks_completed tasks completed");
  usleep($flash_delay);
  &draw_header_line(1,'',"$tasks_completed tasks completed");
  usleep($flash_delay);
  &draw_header_line(1,$convergence,"$tasks_completed tasks completed");
  usleep($flash_delay);
  &set_attroff($header_win,$header_attrs);
  $header_win->attroff(COLOR_PAIR($COLOR_HEADER));
}

#------------------------------------------------------------------

sub set_attron {
  my ($win,$attr) = @_;
  if ( ! defined $attr ) { return; }
  if ( $attr =~ /underline/ ) {
    $win->attron(A_UNDERLINE);
  }
  if ( $attr =~ /bold/ ) {
    $win->attron(A_BOLD);
  }
}

#------------------------------------------------------------------

sub set_attroff {
  my ($win,$attr) = @_;
  if ( ! defined $attr ) { return; }
  if ( $attr =~ /underline/ ) {
    $win->attroff(A_UNDERLINE);
  }
  if ( $attr =~ /bold/ ) {
    $win->attroff(A_BOLD);
  }
  if ( $attr =~ /inverse/ ) {
    $win->attroff(A_REVERSE);
  }
  if ( $attr =~ /standout/ ) {
    $win->attroff(A_STANDOUT);
  }
}

return 1;
