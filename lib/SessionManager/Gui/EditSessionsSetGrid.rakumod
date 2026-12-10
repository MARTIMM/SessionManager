use v6.d;
#use YAMLish;

use Gnome::Gtk4::Grid:api<2>;
use Gnome::Gtk4::Frame:api<2>;
#use Gnome::Gtk4::Picture:api<2>;
use Gnome::Gtk4::Label:api<2>;
use Gnome::Gtk4::Entry:api<2>;
use Gnome::Gtk4::Image:api<2>;
use Gnome::Gtk4::Button:api<2>;
use Gnome::Gtk4::T-enums:api<2>;
use Gnome::Gtk4::Box:api<2>;
use Gnome::Gtk4::Widget:api<2>;

use Gnome::N::N-Object:api<2>;

use GnomeTools::Gtk::DropDown;
use GnomeTools::Gtk::ListView;
use GnomeTools::Gtk::Statusbar;

use SessionManager::Variables;
#use SessionManager::Actions;
use SessionManager::Sessions;
use SessionManager::Config;
#use SessionManager::Gui::Actions;

use SessionManager::Gui::EditTools;

#-------------------------------------------------------------------------------
unit class SessionManager::Gui::EditSessionsSetGrid;
also is Gnome::Gtk4::Grid;

constant ListView = GnomeTools::Gtk::ListView;
constant Statusbar = GnomeTools::Gtk::Statusbar;
constant Label = Gnome::Gtk4::Label;
constant Grid = Gnome::Gtk4::Grid;
constant Button = Gnome::Gtk4::Button;
constant Image = Gnome::Gtk4::Image;
constant Box = Gnome::Gtk4::Box;
constant Widget = Gnome::Gtk4::Widget;
constant Frame = Gnome::Gtk4::Frame;
constant Entry = Gnome::Gtk4::Entry;

constant EDIT_WIDTH = 500;
constant EDIT_HEIGHT = 1000;
constant EDIT_WIDTH-CHARS = 80;

constant DropDown = GnomeTools::Gtk::DropDown;

#`{{
constant Box = Gnome::Gtk4::Box;

#has Entry $!session-overlay;
has Entry $!session-icon;

#has Label $!session-overlay-subst;
has Label $!session-icon-subst;
#has Label $!sessiontitle;

# Fill the session drop down with the session ids and select the first one
#has @!session-ids;

has SessionManager::Actions $!actions;
}}
has SessionManager::Config $!config;

has Hash $!manager-config;
has SessionManager::Variables $!variables;
has DropDown $!set-ids-dd;

has ListView $!sessions-view;
has SessionManager::Sessions $!sessions;
has Entry $!session-set-icon;
has Label $!session-set-icon-subst;
has Frame $!picture-frame;

has Entry $!session-set-id;
has Entry $!session-set-title;
has Label $!session-set-title-subst;

has Entry $!icon-width;
has Entry $!icon-height;

has Statusbar $!statusbar;

#-------------------------------------------------------------------------------
submethod new ( |c --> SessionManager::Gui::EditSessionsSetGrid ) {
  self.new-grid(|c);
}

#-------------------------------------------------------------------------------
submethod BUILD ( ) {
  $!config .= instance;
  $!config.theme.add-css-class( self, 'edit-grid');
  
  $!statusbar .= new;
  $!sessions .= new;
  $!sessions-view .= new(:!multi-select);

#  $!variables .= new;


#  self.init-fields;

  my &addc =
    $SessionManager::Gui::EditTools::add-content2.assuming( self, *);

  my Int $row = 0;
  addc( $row++, make-title('Session Sets'));
  addc( $row++, make-vertical-space);
  addc( $row++, self!dialog-grid);
  addc( $row++, $!statusbar);
  addc( $row++, self!button-row);
  addc( $row++, make-vertical-space);
  addc( $row++, $!sessions-view);

  with $!sessions-view {
#NOTE with set-size-request() many warnings come;
# (sessioneditor:20240): Gtk-WARNING **: 14:24:34.559: Trying to measure
# GtkApplicationWindow 0x3faba110 for height of 1300, but it needs at least 1362
#    .set-size-request( -1, 500);
# The listview will stretch automatically because of the height of the
# variables edit at the first column of the box

    .set-setup( self, 'setup-item');
    .set-bind( self, 'bind-item');
#    .set-unbind( self, 'unbind-item');
    .set-teardown( self, 'teardown-item');

    .set-selection-changed( self, 'change-session-selection');

    my @session-ids = $!sessions.get-session-ids.sort;
#note "$?LINE Session ids: @session-ids.raku()";
    .append(@session-ids);
#    .append($!actions.get-action-idss[^2]);

    # Select the first one
    #.set-selection(0);
  }

#`{{
  addc( $row++, make-vertical-space);
  addc( $row++, make-vertical-space);

  my Entry $search = make-entry;
#    $search.set-size-request( 250, -1);
  with my Button $search-button .= new-button {
    .set-label('Select from list');
    .register-signal( self, 'select-from-list', 'clicked', :$search);
  }
  with my Button $reset-button .= new-button {
    .set-label('Reset search');
    .register-signal( self, 'reset-list', 'clicked', :$search);
  }

  my Box $bt-box .= new-box( GTK_ORIENTATION_HORIZONTAL, 10);
  $bt-box.append($search);
  $bt-box.append($search-button);
  $bt-box.append($reset-button);
  addc( $row++, $bt-box);
  addc( $row++, make-vertical-space);
}}
}

#-------------------------------------------------------------------------------
method change-session-selection ( UInt $position, @selections ) {
  my Str $sid = $!session-set-id.get-text;
note "$?LINE $position, $sid, @selections.raku()";
  $!config.toggle-session-set( $sid, @selections[0]);
  $!sessions-view.splice( $position, 1, @selections[0]);
  # Set focus to that line
  $!sessions-view.scroll-to( $position, GTK_LIST_SCROLL_FOCUS, N-Object);
}

#-------------------------------------------------------------------------------
method setup-item ( --> Widget ) {
  my Label $session-id = make-label();
  my Label $session-title = make-label();
  my Image $used = make-image;

  with my Grid $grid .= new-grid {
    .attach( $used, 0, 0, 2, 2);
    .attach( $session-id, 2, 0, 1, 1);
    .attach( $session-title, 2, 1, 1, 1);
  }

  $grid;
}

#-------------------------------------------------------------------------------
method bind-item ( Grid() $grid, Str $name ) {
#note $?LINE;
  my Hash $session-object = $!sessions.get-session($name);
  set-text-at( 2, 0, $name, $grid);
  set-text-at(
    2, 1, $!variables.substitute-vars($session-object<title>//''), $grid
  );

  my Str $session-set-id = $!set-ids-dd.get-text;
  my Bool $name-inuse = $!config.is-session-inuse( $session-set-id, $name);
  set-image-at( 0, 0, 'green', $name-inuse, $grid);
}

#`{{
#-------------------------------------------------------------------------------
method check-action-inuse ( Str:D $name --> Bool ) {
  # Check if action is used in the sessions store
  $!sessions.is-action-in-use($name);
}
}}

#-------------------------------------------------------------------------------
#method unbind-item

#-------------------------------------------------------------------------------
method teardown-item ( Grid() $grid ) {
  $grid.clear-object;
}

#-------------------------------------------------------------------------------
method !dialog-grid ( --> Grid ) {
#`{{
  $!sessions-dd.set-selection-changed( self, 'trap-select-session');

  # Fill the session drop down with the session ids and select the first one
  my @session-ids = $!sessions.get-session-ids.sort;
  if @session-ids.elems {
    $!sessions-dd.append(@session-ids);
  }
}}
  $!session-set-id .= new-entry;
  $!session-set-title .= new-entry;
  $!session-set-icon .= new-entry;
  $!icon-width .= new-entry;
  $!icon-height .= new-entry;
  $!session-set-title-subst = make-label;
  $!session-set-icon-subst = make-label;
  $!picture-frame = make-picture-frame;

  # Create and fill the dropdown with the session set ids
  with $!set-ids-dd .= new {
    # Enable all default event processing 
    .set-events;

    # Get the ids and add to dropdown
    my @sids = $!config.get-session-set-ids;
    .append(@sids);

    # Set select event
    .set-selection-changed( self, 'trap-select-session');
  }

  # Call routine to explicitly select the current entry. Calling
  # .select(@sids[0]) does not work because it is already selected
  self.trap-select-session;

  my Grid $dialog-grid .= new-grid;
  $dialog-grid.set-column-homogeneous(True);
  my &addc =
    $SessionManager::Gui::EditTools::add-content1.assuming( $dialog-grid, *);

  # Add entries and dropdown widgets in the dialog
  my Int $row = 0;

note "$?LINE session set";
  addc( $row++, 'Session Set Ids', 3, $!set-ids-dd);
  addc( $row++, 'Session Set Id', 3, $!session-set-id,);
  addc( $row++, 'Session Set Title', 3, $!session-set-title);
  addc( $row++, ' ', 3, $!session-set-title-subst);

  addc(
    $row++, 'Picture size w x h', $!icon-width, $!icon-height,
    make-horizontal-strut
  );
  addc( $row++, 'Picture', 3, $!session-set-icon);
  addc( $row++, '', 3, $!session-set-icon-subst);
  addc( $row++, '', 2, make-horizontal-strut, $!picture-frame);

#`{{
#  addc( $row, 'Session Set Picture', $!session-set-icon);
#  $dialog-grid.attach( $!picture-frame, 2, $row++, 1, 4);
#  addc( $row++, '', $!session-set-icon-subst);

  # Add 2 empty rows to make above lines smaller, note the size
  # of 4 rows for the image.
  my &addc2 =
    $SessionManager::Gui::EditTools::add-content2.assuming( $dialog-grid, *);
  addc2( $row++, make-vertical-space);
  addc2( $row++, make-vertical-space);
}}
#`{{
  addc( $row++, 'Title', $!session-title, :columns(2));
  addc( $row++, '', $!session-title-subst);
#  .add-content( 'Icon', $!session-overlay, $!session-overlay-subst);

  addc( $row, 'Picture', $!session-icon);
  $dialog-grid.attach( $!picture-frame, 2, $row++, 1, 4);
  addc( $row++, '', $!session-icon-subst);

  # Add 2 empty rows to make above lines smaller, note the size
  # of 4 rows for the image.
  my &addc2 =
    $SessionManager::Gui::EditTools::add-content2.assuming( $dialog-grid, *);
  addc2( $row++, make-vertical-space);
  addc2( $row++, make-vertical-space);

  # Add buttons to the dialog
#  .add-button( self, 'do-add-session', 'Add');
#    .add-button( self, 'do-rename-session', 'Rename');
#    .add-button( self, 'do-change-session', 'Change');
#  .add-button( $!dialog, 'destroy-dialog', 'Done');
}}

  $dialog-grid
}

#-------------------------------------------------------------------------------
method !button-row ( --> Box ) {

  my Button $button;
  with my Box $button-row .= new-box( GTK_ORIENTATION_HORIZONTAL, 4) {
#    my Label $hstrut = make-label;
#    $hstrut.set-text('');
#    .append($hstrut);

    with $button .= new-button {
      .set-label('Add Session Set');
      .register-signal( self, 'add-session-set', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Rename Session Set');
      .register-signal( self, 'rename-session-set', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Modify Session Set');
      .register-signal( self, 'modify-session-set', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Delete Session Set');
      .register-signal( self, 'delete-session-set', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Make Desktop Entry File');
      .register-signal( self, 'make-desktop-entry', 'clicked');
    }
    .append($button);
#`{{
    with $button .= new-button {
      .set-label('Rename');
      .register-signal( self, 'session-rename', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Modify');
      .register-signal( self, 'session-modify', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Delete');
      .register-signal( self, 'session-delete', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Change Action Selection');
      .register-signal( self, 'change-action-selection', 'clicked');
    }
    .append($button);
}}
  }
  $button-row
}

#-------------------------------------------------------------------------------
method add-session-set ( ) {
  my $set-id = $!session-set-id.get-text;

  my Str $title = $!session-set-title.get-text;
  $!session-set-title-subst.set-text($!variables.substitute-vars($title));

  my Str $icon = $!config.set-picture($!session-set-icon.get-text);
  $!session-set-icon-subst.set-text($!variables.substitute-vars($icon));

  my @sids = ();
  for $!sessions.get-session-ids.sort -> $sid {
    @sids.push: $sid if $!config.is-session-inuse( $set-id, $sid);
  }
  my $icon-width = $!icon-width.get-text;
  my $icon-height = $!icon-height.get-text;
  my Hash $set = %(
    :theme(%(
      :$title, :$icon,
      :icon-size(
        ?$icon-width ?? $icon-width !! 200,
        ?$icon-height ?? $icon-height !! 200,
      )
    )),
    :@sids,
  );

  my Bool $ok = $!config.add-sesion-set( $set-id, $set);
  if $ok {
    #$!set-ids-dd.append($set-id);
    my UInt $original-pos = $!set-ids-dd.get-selected;
    $!set-ids-dd.splice( $original-pos, 0, $set-id);
    $!set-ids-dd.select($set-id);
    $!statusbar.set-status("Session set added");
  }

  else {
    $!statusbar.set-status("Failed to add session set, duplicate");
  }
}

#-------------------------------------------------------------------------------
#| modify-session-set() is called from a button 'Modify Session Set' event.
method modify-session-set ( ) {
  # Get the session id from the session ids dropdown
  my $set-id = $!set-ids-dd.get-text;

  # Get the changed values to store in the Hash $set
  my Str $title = $!session-set-title.get-text;
  $!session-set-title-subst.set-text($!variables.substitute-vars($title));

  my Str $icon = $!config.set-picture($!session-set-icon.get-text);
  $!session-set-icon-subst.set-text($!variables.substitute-vars($icon));

  my @sids = ();
  for $!sessions.get-session-ids.sort -> $sid {
    @sids.push: $sid if $!config.is-session-inuse( $set-id, $sid);
  }
  my $icon-width = $!icon-width.get-text.Int;
  my $icon-height = $!icon-height.get-text.Int;

  # Set the Hash with new values
  my Hash $set = %(
    :theme(%(
      :$title, :$icon,
      :icon-size(
        ?$icon-width ?? $icon-width !! 200,
        ?$icon-height ?? $icon-height !! 200,
      )
    )),
    :@sids,
  );

  # Call the method to set the new values
  my Bool $ok = $!config.modify-sesion-set( $set-id, $set);
  if $ok {
    $!statusbar.set-status("Session set modified");
  }

  else {
    $!statusbar.set-status("Failed to modify session set");
  }
}

#-------------------------------------------------------------------------------
method rename-session-set ( ) {
  # Get the old session id from the session ids dropdown
  my $old-set-id = $!set-ids-dd.get-text;

  # Get the new session id from the session text entry
  my $new-set-id = $!session-set-id.get-text;

  my Bool $ok = $!config.rename-sesion-set( $old-set-id, $new-set-id);
  if $ok {
    my UInt $original-pos = $!set-ids-dd.get-selected;
    $!set-ids-dd.splice( $original-pos, 1, $new-set-id);
    $!set-ids-dd.select($new-set-id);
    $!statusbar.set-status("Session set renamed");
  }

  else {
    $!statusbar.set-status("Failed to rename session set");
  }
}

#-------------------------------------------------------------------------------
method delete-session-set ( ) {
  # Get the session id from the session ids dropdown
  my $set-id = $!set-ids-dd.get-text;
  my Bool $ok = $!config.delete-sesion-set($set-id);
  if $ok {
    my UInt $original-pos = $!set-ids-dd.get-selected;
    $!set-ids-dd.splice( $original-pos, 1);
    $!statusbar.set-status("Session set deleted");
  }

  else {
    $!statusbar.set-status("Failed to delete session set");
  }
}

#-------------------------------------------------------------------------------
method make-desktop-entry ( ) {
  my Str $set-id = $!set-ids-dd.get-text;
  my Str $title = $!variables.substitute-vars($!session-set-title.get-text);
  my Str $icon = $!variables.substitute-vars(
    $!config.set-picture($!session-set-icon.get-text)
  );
note "$?LINE $set-id, $title, $icon.IO.basename()";
note "$?LINE ", $*REPO.gist;

#TODO make MimeType=application/x-sessionmanager;

  my Str $desktop-entry-content = Q:qq:to/EOCONTENT/;
    [Desktop Entry]
    Comment=$title
    Exec=sessionmanager --session '$set-id' '$*config-directory'
    GenericName=Session Manager
    # Icon is also visible when starting
    Icon=$icon
    MimeType=application/x-sessionmanager;
    Name=sessionmanager
    NoDisplay=true
    Path=/home/marcel/Languages/Raku/Projects/SessionManager
    PrefersNonDefaultGPU=false
    StartupNotify=true
    Terminal=false
    TerminalOptions=
    Type=Application
    X-KDE-SubstituteUID=false
    X-KDE-Username=
    EOCONTENT

  my Str $desktop-dir = $*config-directory ~ 'Desktops';
  mkdir $desktop-dir, 0o750 unless $desktop-dir.IO.e;
  "$desktop-dir/$set-id.desktop".IO.spurt($desktop-entry-content);

note "$?LINE\n", $desktop-entry-content;
}

#-------------------------------------------------------------------------------
# Selecting from session dropdown must set the id and title text entry
method trap-select-session ( ) {
  $!statusbar.set-status('');

  my Str $set-id = $!set-ids-dd.get-text;
  my Hash $session-set = $!config.get-sesion-set($set-id);

  $!session-set-id.set-text($set-id);

  my Str $t = $session-set<theme><title> // '';
  $!session-set-title.set-text($t);
  $!session-set-title-subst.set-text($!variables.substitute-vars($t));

#  my Int $w = ($session-set<theme><icon-size> // [])[0].Int;
#  my Int $h = ($session-set<theme><icon-size> // [])[1].Int;
  my Int ( $w, $h) = ($session-set<theme><icon-size> // [])[0..1]>>.Int;
  $!icon-width.set-text($w);
  $!icon-height.set-text($h);

  $t = $session-set<theme><icon> // '';
  $!session-set-icon.set-text($t);
  $!session-set-icon-subst.set-text($!variables.substitute-vars($t));

  my Str $pic = $!session-set-icon-subst.get-text // '';
  my Str $message = set-picture-in-frame( $pic, $!picture-frame);
  $!statusbar.set-status($message) if ?$message;

  my UInt $n-items = $!sessions-view.get-n-items;
  for ^$n-items -> $item-pos {
    my Str $item = $!sessions-view.get-string($item-pos);
    $!sessions-view.splice( $item-pos, 1, $item);
  }
}

=finish

#-------------------------------------------------------------------------------
method session-add ( ) {
  my Str $sid = $!session-id.get-text;
  my Str $current-sid = $!sessions-dd.get-text;

  if $sid eq $current-sid {
    $!statusbar.set-status("$sid already defined");
  }

  else {
    # Set the title, icon and overlay of the session
    $!sessions.set-session-title( $sid, $!session-title.get-text);
    $!sessions.set-session-icon( $sid, $!session-icon.get-text);
#    $!sessions.set-session-overlay( $sid, $!session-overlay.get-text);

    # Always add actions key and an empty list of actions
    $!sessions.set-actions($sid);

    # Add to the dropdown list and select
    $!sessions-dd.append($sid);
    $!sessions-dd.select($sid);

    # Success
    $!statusbar.set-status("$sid successfully added");
  }
}

#-------------------------------------------------------------------------------
method session-rename ( ) {
  my Str $new-sid = $!session-id.get-text;
  my Str $old-sid = $!sessions-dd.get-text;
  if $new-sid eq $old-sid {
    $!statusbar.set-status("$new-sid already defined");
  }

  else {
    $!sessions.rename-session( $old-sid, $new-sid);

#    my UInt $original-pos = $!sessions-dd.get-selection(:rows)[0];
#note "$?LINE $original-pos";
#    $!sessions-dd.splice( $original-pos, 1, $new-sid);
    refill-dropdown( $!sessions-dd, $!sessions.get-session-ids.sort);
    $!sessions-dd.select($new-sid);
    $!statusbar.set-status("$old-sid successfully renamed to $new-sid");
  }
}

#-------------------------------------------------------------------------------
method session-modify ( ) {
  my SessionManager::Config $config .= instance;
  my Str $sid = $!session-id.get-text;
#  my Str $current-sid = $!sessions-dd.get-text;

  # Change the title, icon and overlay of the session
  $!sessions.set-session-title( $sid, $!session-title.get-text);
  $!sessions.set-session-icon(
    $sid, $config.set-picture($!session-icon.get-text)
  );
#  $!sessions.set-session-overlay(
#    $sid, $config.set-picture($!session-overlay.get-text)
#  );

  # Success
  $!sessions-dd.select($sid);
  $!statusbar.set-status("$sid successfully modified");
}

#-------------------------------------------------------------------------------
method session-delete ( ) {
  my Bool $actions-found = False;

  my Str $sid = $!sessions-dd.get-text;

  $!sessions.delete-session($sid);
  my @session-ids = $!sessions.get-session-ids.sort;
  $!sessions-dd.select(@session-ids[0]) if ?@session-ids;

#    my UInt $original-pos = $!sessions-dd.get-selection(:rows)[0];
#note "$?LINE $original-pos";
#    $!sessions-dd.splice( $original-pos, 1);
  refill-dropdown( $!sessions-dd, $!sessions.get-session-ids.sort);
  $!statusbar.set-status("Session '$sid' deleted");
}

#-------------------------------------------------------------------------------
method change-action-selection ( UInt $position, @selections ) {
  my Str $sid = $!session-id.get-text;
  $!sessions.toggle-action( $sid, @selections[0]);
  $!actions-view.splice( $position, 1, @selections[0]);
}

#-------------------------------------------------------------------------------
method select-from-list ( Entry :$search ) {
  my Str $search-text = $search.get-text;
  my @actions = $!actions.get-action-ids.sort: {$^a.lc leg $^b.lc};
  $!actions-view.remove(0..^@actions.elems);
  for @actions -> $item {
    $!actions-view.append($item) if $item ~~ m/ $search-text /;
  }
}

#-------------------------------------------------------------------------------
method reset-list ( Entry :$search ) {
  $!actions-view.remove(^$!actions-view.get-n-items);
  $!actions-view.append($!actions.get-action-ids.sort: {$^a.lc leg $^b.lc});
  $search.set-text('');# if $search.defined;
}

#-------------------------------------------------------------------------------
method init-fields ( Bool :$id-is-sensitive = True, :$id-only = False ) {

  with $!session-id .= new-entry {
    .set-sensitive($id-is-sensitive);
    .set-placeholder-text('unique session id');
  }

  with $!session-title .= new-entry {
    .set-sensitive(!$id-only);
#    .set-has-tooltip(True);
  }

  with $!session-icon .= new-entry {
    .set-sensitive(!$id-only);
#    .set-has-tooltip(True);
  }

  $!picture-frame = make-picture-frame;

#  with $!session-overlay .= new-entry {
#    .set-sensitive(!$id-only);
#    .set-has-tooltip(True);
#  }

  $!session-title-subst .= new-label;
  $!session-title-subst.set-halign(GTK_ALIGN_START);

  $!session-icon-subst .= new-label;
  $!session-icon-subst.set-halign(GTK_ALIGN_START);

#  $!session-overlay-subst .= new-label;
#  $!session-overlay-subst.set-halign(GTK_ALIGN_START);

#  with $!sessiontitle .= new-label {
#    .set-sensitive(!$id-only);
#  }

  # Setup the dropdown to show the session ids
  with $!sessions-dd .= new {
    .set-events;
  }

  # Setup the dropdown to show groups in a session
  with $!groups-dd .= new {
    .set-events;
  }

  with $!group-title .= new-entry {
    .set-sensitive(!$id-only);
#    .set-has-tooltip(True);
  }

  $!group-title-subst .= new-label;
  $!group-title-subst.set-halign(GTK_ALIGN_START);

  with $!actions-view .= new(:!multi-select) {
#NOTE with set-size-request() many warnings come;
# (sessioneditor:20240): Gtk-WARNING **: 14:24:34.559: Trying to measure
# GtkApplicationWindow 0x3faba110 for height of 1300, but it needs at least 1362
#    .set-size-request( -1, 500);
# The listview will stretch automatically because of the height of the
# variables edit at the first column of the box

    .set-setup( self, 'setup-item');
    .set-bind( self, 'bind-item');
#    .set-unbind( self, 'unbind-item');
    .set-teardown( self, 'teardown-item');

    .set-selection-changed( self, 'change-action-selection');

    .append($!actions.get-action-ids.sort: {$^a.lc leg $^b.lc});
#    .append($!actions.get-action-idss[^2]);

    # Select the first one
    #NOTE select changes are for adding/removing actions to session.
    #set-selection(0);
  }
}

#-------------------------------------------------------------------------------
# Selecting from session dropdown must set the id and title text entry
method trap-select-session ( ) {
  $!statusbar.set-status('');

  my Str $sid = $!sessions-dd.get-text;
  $!session-id.set-text($sid);

  my Str $t = $!sessions.get-session-title($sid);
  $!session-title.set-text($t);
  $!session-title-subst.set-text($!variables.substitute-vars($t));

  $t = $!sessions.get-session-icon($sid);
  $!session-icon.set-text($t);
  $!session-icon-subst.set-text($!variables.substitute-vars($t));

  my Str $pic = $!session-icon-subst.get-text;
  my Str $message = set-picture-in-frame( $pic, $!picture-frame);
  $!statusbar.set-status($message) if ?$message;
}

#-------------------------------------------------------------------------------
method setup-item ( ) {
  my Label $action-id = make-label;
  my Label $action-value = make-label;
  my Image $used = make-image;

  with my Grid $grid .= new-grid {
    .attach( $used, 0, 0, 2, 2);
    .attach( $action-id, 2, 0, 1, 1);
    .attach( $action-value, 2, 1, 1, 1);
  }

  $grid;
}

#-------------------------------------------------------------------------------
method bind-item ( Gnome::Gtk4::Grid() $grid, Str $name ) {
  my Hash $action-object = $!actions.get-raw-action($name);
  set-text-at( 2, 0, $name, $grid);
  set-text-at( 2, 1, $action-object<t>//'', $grid);

  my Str $sessionid = $!sessions-dd.get-text;
  my Bool $name-inuse = $!sessions.is-action-in-use-in-session(
    $sessionid, $name
  );

  # Select the items found in this group
#  my @group-actions = $!sessions.get-actions($sessionid);
#  @group-actions.push: $!actions-view.find($ga);
#  $!actions-view.set-selection(@group-actions);

  set-image-at( 0, 0, 'green', $name-inuse, $grid);
}

#-------------------------------------------------------------------------------
method check-action-inuse ( Str:D $name --> Bool ) {
  # Check if action is used in the sessions store
  $!sessions.is-action-in-use($name);
}

#-------------------------------------------------------------------------------
#method unbind-item

#-------------------------------------------------------------------------------
method teardown-item ( Gnome::Gtk4::Grid() $grid ) {
  $grid.clear-object;
}
