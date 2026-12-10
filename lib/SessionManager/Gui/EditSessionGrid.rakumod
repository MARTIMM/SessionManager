use v6.d;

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

use Gnome::N::GlibToRakuTypes:api<2>;
use Gnome::N::N-Object:api<2>;

use Gnome::GObject::T-signal;

use GnomeTools::Gtk::DropDown;
use GnomeTools::Gtk::ListView;
use GnomeTools::Gtk::Statusbar;

use SessionManager::Variables;
use SessionManager::Actions;
use SessionManager::Sessions;
use SessionManager::Config;

use SessionManager::Gui::Actions;
#use SessionManager::Gui::ActionsView;
use SessionManager::Gui::EditTools;

#-------------------------------------------------------------------------------
unit class SessionManager::Gui::EditSessionGrid;
also is Gnome::Gtk4::Grid;

constant DropDown = GnomeTools::Gtk::DropDown;
#constant ListView = GnomeTools::Gtk::ListView;
constant Statusbar = GnomeTools::Gtk::Statusbar;

constant Entry = Gnome::Gtk4::Entry;
constant Label = Gnome::Gtk4::Label;
constant Grid = Gnome::Gtk4::Grid;
constant Button = Gnome::Gtk4::Button;
constant Box = Gnome::Gtk4::Box;
constant Image = Gnome::Gtk4::Image;
constant Widget = Gnome::Gtk4::Widget;
#constant Picture = Gnome::Gtk4::Picture;
constant Frame = Gnome::Gtk4::Frame;

constant EDIT_WIDTH = 500;
constant EDIT_HEIGHT = 1000;
constant EDIT_WIDTH-CHARS = 80;


has Entry $!session-id;
has Entry $!session-title;
#has Entry $!session-overlay;
has Entry $!session-icon;
has Frame $!picture-frame;

has Label $!session-title-subst;
#has Label $!session-overlay-subst;
has Label $!session-icon-subst;
#has Label $!sessiontitle;

# Setup the dropdown to show the session ids and groups
has DropDown $!sessions-dd;
#has DropDown $!groups-dd;
has Statusbar $!statusbar;

#has Entry $!group-title;
#has Label $!group-title-subst;

# Fill the session drop down with the session ids and select the first one
#has @!session-ids;

has SessionManager::Config $!config;
has SessionManager::Sessions $!sessions;
has SessionManager::Actions $!actions;
has SessionManager::Variables $!variables;

has GnomeTools::Gtk::ListView $!actions-view;
has UInt $!trap-event-id;

#-------------------------------------------------------------------------------
submethod new ( |c --> SessionManager::Gui::EditSessionGrid ) {
  self.new-grid(|c);
}

#-------------------------------------------------------------------------------
submethod BUILD ( ) {
  $!config .= instance;
  $!config.theme.add-css-class( self, 'edit-grid');

  $!sessions .= new;
  $!actions .= new;
  $!variables .= new;
  $!statusbar .= new;

  # Create widgets
  self.init-fields;

  # Make a grid of fields and fill widgets
  my Grid $grid = self!dialog-grid;

  # Setup a new function to add fields to the main grid
  my &addc =
    $SessionManager::Gui::EditTools::add-content2.assuming( self, *);

  # Use the addc() function to create fields in the main grid
  my Int $row = 0;
  addc( $row++, make-title('Sessions'));
  addc( $row++, make-vertical-space);
  addc( $row++, $grid);
  addc( $row++, $!statusbar);
  addc( $row++, self!button-row);
  addc( $row++, make-vertical-space);
  addc( $row++, $!actions-view);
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

  # Explicitly call to fill the listview
  self.reset-list(:$search);

  my Box $bt-box .= new-box( GTK_ORIENTATION_HORIZONTAL, 10);
  $bt-box.append($search);
  $bt-box.append($search-button);
  $bt-box.append($reset-button);
  addc( $row++, $bt-box);
  addc( $row++, make-vertical-space);

  self!setup-tap;
}

#--[Setup tap]------------------------------------------------------------------
=begin pod
=head2 setup-tap

C<setup-tap()> method is a private method. Its purpose is to setup a tap to receive commands which influences the actions list displayed in the listview. For instance, when the B<EditActionGrid> modifies an action, adds a new one or removes an unused one, those changes must also be reflected in the list used here.

=end pod

method !setup-tap ( ) {

  # Setup a tap to listen for notifications
  $!config.get-supply.tap(
    -> Hash $command {

      if $command<code> ~~ ACTIONS_USER {

        # With it, there are other keys at the same level for the operations.
        with $command {
          when .<update>:exists {
            self!update-listview(.<items>);
          }

          when .<splice>:exists {
            self!splice-listview( .<pos>, .<nremove> // 0, .<replace>);
          }

#          when .<fill>:exists {
#            self!fill-listview( .<items>);
#          }
        }
      }
    }
  );
}

#--[tap commands]---------------------------------------------------------------
method !update-listview ( @items ) {
  with $!actions-view {
    # remove 0..^n items from list
    my UInt $n = .get-n-items;
    .remove(^$n) if ?$n;

    # Add the new/modified items
    .append(@items);
  }
}


#-------------------------------------------------------------------------------
method !splice-listview ( UInt $pos, UInt $nr, *@replace) {
  with $!actions-view {
    if ?@replace {
      .splice( $pos, $nr, @replace);
    }

    else {
      .splice( $pos, $nr, gpointer);
    }

    # Set focus to that line
    .scroll-to( $pos, GTK_LIST_SCROLL_FOCUS, N-Object);
  }
}

#`{{
#-------------------------------------------------------------------------------
method !fill-listview ( @items ) {

  # remove 0..^n items from list
  my UInt $n = self.get-n-items;
  self.remove(^$n) if ?$n;

  # Add the new/modified items
  self.append(@items);
}
}}

#--[emit to other taps]---------------------------------------------------------
=begin pod
=head1 Emitter methods

The methods in this class can call C<send-actions-config()> to notify the maintainer of the actions list, that the action is in use or not. C<send-local-updates()> is used to update the list locally to show that the action is used by the current selected session.

=head2 send-actions-config

Call C<send-actions-config()> to notify the maintainer of the actions list, that the action is in use or not, i.e. B<EditActionGrid>.

=head2 send-local-update

Call C<send-local-updates()> to update the list used in this class to show that an action is used by the current selected session.

=end pod

method !send-actions-config ( |c ) {
  $!config.emit-data( :code(ACTIONS_EDITOR), |c);
}

method !send-local-update ( |c ) {
#note "$?LINE ", c.raku;
  $!config.emit-data( :code(ACTIONS_USER), |c);
}

#--[Other Methods]--------------------------------------------------------------
method !dialog-grid ( --> Grid ) {

  # Fill the session drop down with the session ids and select the first one
  my @session-ids = $!sessions.get-session-ids.sort;
  $!sessions-dd.append(@session-ids) if @session-ids.elems;
  $!trap-event-id = $!sessions-dd.set-selection-changed(
    self, 'trap-select-session'
  );

  # Call routine to explicitly select the current entry. Calling
  # .select(@sids[0]) does not work because it is already selected
  self.trap-select-session;

  my Grid $dialog-grid .= new-grid;
  $dialog-grid.set-column-homogeneous(True);
  my &addc =
    $SessionManager::Gui::EditTools::add-content1.assuming( $dialog-grid, *);

  # Add entries and dropdown widgets in the dialog
  my Int $row = 0;
  addc( $row++, 'Session list', $!sessions-dd, :columns(3));
  addc( $row++, 'Session id', $!session-id, :columns(3));
  addc( $row++, 'Title', $!session-title, :columns(3));
  addc( $row++, '', $!session-title-subst, :columns(3));
#  .add-content( 'Icon', $!session-overlay, $!session-overlay-subst);
  addc( $row++, 'Picture', $!session-icon, :columns(3));
  addc( $row++, '', $!session-icon-subst, :columns(3));
  addc( $row++, '', 2, make-horizontal-strut, $!picture-frame);

#`{{
#  addc( $row, 'Picture', $!session-icon);
#  $dialog-grid.attach( $!picture-frame, 2, $row++, 1, 4);
#  addc( $row++, '', $!session-icon-subst);

  # Add 2 empty rows to make above lines smaller, note the size
  # of 4 rows for the image.
  my &addc2 =
    $SessionManager::Gui::EditTools::add-content2.assuming( $dialog-grid, *);
  addc2( $row++, make-vertical-space);
  addc2( $row++, make-vertical-space);
}}

  # Add buttons to the dialog
#  .add-button( self, 'do-add-session', 'Add');
#    .add-button( self, 'do-rename-session', 'Rename');
#    .add-button( self, 'do-change-session', 'Change');
#  .add-button( $!dialog, 'destroy-dialog', 'Done');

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
      .set-label('Add');
      .register-signal( self, 'session-add', 'clicked');
    }
    .append($button);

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
      .set-label('Save');
      .register-signal( self, 'session-save', 'clicked');
    }
    .append($button);
  }

  $button-row
}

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

    # Notify the actions listview for any changes in the actions list
    self.reset-list;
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

    my @l = |$!sessions.get-session-ids.sort;
    loop ( my $pos = 0; $pos < @l.elems; $pos++) {
      last if @l[$pos] eq $old-sid;
    }
    $!sessions-dd.splice( $pos, 1, $new-sid);

    $!sessions.rename-session( $old-sid, $new-sid);
#`{{
    # When the drop down is changed and refilled, we must prevent
    # events breaking loose when one by one the entries are filled
    # in the drop down.
    my Gnome::GObject::T-signal $t-signal .= new;
    $t-signal.handler-disconnect( $!sessions-dd, $!trap-event-id);
    refill-dropdown( $!sessions-dd, $!sessions.get-session-ids.sort);
    $!sessions-dd.select($new-sid);
    $!statusbar.set-status("$old-sid successfully renamed to $new-sid");

    $!trap-event-id = $!sessions-dd.set-selection-changed(
      self, 'trap-select-session'
    );
    self.trap-select-session;
}}
  }
}

#-------------------------------------------------------------------------------
method session-modify ( ) {
  my Str $sid = $!session-id.get-text;
#  my Str $current-sid = $!sessions-dd.get-text;

  # Change the title, icon and overlay of the session
  $!sessions.set-session-title( $sid, $!session-title.get-text);
  $!sessions.set-session-icon(
    $sid, $!config.set-picture($!session-icon.get-text)
  );
#  $!sessions.set-session-overlay(
#    $sid, $!config.set-picture($!session-overlay.get-text)
#  );

  # Success
  $!sessions-dd.select($sid);
  $!statusbar.set-status("$sid successfully modified");

  # Notify EditActionGrid for any changes in the actions list
  self.reset-list;
}

#-------------------------------------------------------------------------------
method session-delete ( ) {
  my Bool $actions-found = False;

  my Str $sid = $!sessions-dd.get-text;

  my @l = |$!sessions.get-session-ids.sort;
  loop ( my $pos = 0; $pos < @l.elems; $pos++) {
    last if @l[$pos] eq $sid;
  }
  $!sessions-dd.splice( $pos, 1, gpointer);

  $!sessions.delete-session($sid);
  my @session-ids = $!sessions.get-session-ids.sort;
  $!sessions-dd.select(@session-ids[0]) if ?@session-ids;

#    my UInt $original-pos = $!sessions-dd.get-selection(:rows)[0];
#note "$?LINE $original-pos";
#  refill-dropdown( $!sessions-dd, $!sessions.get-session-ids.sort);

  $!statusbar.set-status("Session '$sid' deleted");

  # Notify EditActionGrid for any changes in the actions list
  self.reset-list;
}

#-------------------------------------------------------------------------------
method session-save ( ) {
  SessionManager::Sessions.new.save;
}

##`{{
#-------------------------------------------------------------------------------
method change-action-selection ( UInt $position, @selections ) {
  my Str $sid = $!session-id.get-text;
  $!sessions.toggle-action( $sid, @selections[0]);

  # Update list to update selection for this session
  self!send-local-update(
    :splice, :pos($position), :nremove(1), :replace(@selections[0])
  );

  # Notify the actions config list the usage of the action.
  self!send-actions-config(
    :splice, :pos($position), :nremove(1), :replace(@selections[0])
  );
}
#}}

#-------------------------------------------------------------------------------
method select-from-list ( Entry :$search ) {
  my Str $search-text = $search.get-text;
  $!actions.get-action-ids.map({m/ $search-text /}).sort({$^a.lc leg $^b.lc});
##`{{
#  my Str $sessionid = $!sessions-dd.get-text;
  self!send-local-update(
    :update,
    :items($!actions.get-action-ids.sort({$^a.lc leg $^b.lc}).grep(/$search/))
  );
#}}
#`{{
  my @actions = $!actions.get-action-ids.sort: {$^a.lc leg $^b.lc};
  $!actions-view.remove(0..^@actions.elems);
  for @actions -> $item {
    $!actions-view.append($item) if $item ~~ m/ $search-text /;
  }
}}
}

#-------------------------------------------------------------------------------
method reset-list ( Entry :$search ) {
  self!send-local-update(
    :update,
    :items($!actions.get-action-ids.sort({$^a.lc leg $^b.lc}))
  );
  $search.set-text('') if $search.defined;

#  $!actions-view.remove(^$!actions-view.get-n-items);
#  $!actions-view.append($!actions.get-action-ids.sort: {$^a.lc leg $^b.lc});
#`{{
  my Str $sessionid = $!sessions-dd.get-text;
  self!do-actions-view(
    :fill, :$sessionid,
    :items($!actions.get-action-ids.sort: {$^a.lc leg $^b.lc})
  );
}}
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
  #with $!groups-dd .= new {
  #  .set-events;
  #}

  #with $!group-title .= new-entry {
  #  .set-sensitive(!$id-only);
#    .set-has-tooltip(True);
  #}

  #$!group-title-subst .= new-label;
  #$!group-title-subst.set-halign(GTK_ALIGN_START);

##`{{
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

    # Select the first one
    #NOTE select changes are for adding/removing actions to session.
    #set-selection(0);
  }
#}}
#`{{
  role bind-role {
    has Str $.sessionid;

    method bind-item ( Gnome::Gtk4::Grid() $grid, Str $name ) {
      my Hash $action-object = $!actions.get-raw-action($name);

      set-text-at( 2, 0, $name, $grid);
      set-text-at( 2, 1, $action-object<t>//'', $grid);

      my Bool $name-inuse = $!sessions.is-action-in-use-in-session(
        $!sessions-dd.get-text, $name
      );

      set-image-at(
        0, 0, 'green', $name-inuse, $grid
      );
    }
  }

#  my Callable $check-led-on-off-function =
#    $!sessions.^lookup('is-action-in-use-in-session');
#  $check-led-on-off-function .= assuming( $!sessions, *, *);
  $!actions-view .= new(
    :!multi-select, :supply-code(ACTIONS_USE_VIEW) #, :$check-led-on-off-function
  ) but bind-role;
}}
}

#-------------------------------------------------------------------------------
# Selecting from session dropdown must set the id and title text entry
method trap-select-session ( ) {
  $!statusbar.set-status('');

  my Str $sid = $!sessions-dd.get-text;
  $!session-id.set-text($sid);
note "$?LINE, $sid";

  self!send-local-update(
    :update,
    :items($!actions.get-action-ids.sort({$^a.lc leg $^b.lc}))
  );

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

##`{{
#--[listview callbacks]---------------------------------------------------------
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
  if ?$action-object {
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

  else {

  }
}

#-------------------------------------------------------------------------------
#method unbind-item

#-------------------------------------------------------------------------------
method teardown-item ( Gnome::Gtk4::Grid() $grid ) {
  $grid.clear-object;
}
#}}

=finish

#-------------------------------------------------------------------------------
method check-action-inuse ( Str:D $name --> Bool ) {
  # Check if action is used in the sessions store
  $!sessions.is-action-in-use($name);
}

