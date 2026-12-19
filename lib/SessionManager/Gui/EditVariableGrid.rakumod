use v6.d;

use SessionManager::Variables;
use SessionManager::Actions;
use SessionManager::Sessions;
use SessionManager::Config;

use SessionManager::Gui::EditTools;

#use GnomeTools::Gtk::Dialog;
use GnomeTools::Gtk::DropDown;
use GnomeTools::Gtk::ListView;
use GnomeTools::Gtk::Statusbar;

use Gnome::Gtk4::Grid:api<2>;
use Gnome::Gtk4::Label:api<2>;
use Gnome::Gtk4::Entry:api<2>;
use Gnome::Gtk4::Image:api<2>;
use Gnome::Gtk4::Button:api<2>;
use Gnome::Gtk4::T-enums:api<2>;
use Gnome::Gtk4::Box:api<2>;

use Gnome::N::GlibToRakuTypes:api<2>;
use Gnome::N::N-Object:api<2>;

#use Gnome::Pango::T-layout:api<2>;

#use YAMLish;

#-------------------------------------------------------------------------------
unit class SessionManager::Gui::EditVariableGrid;
also is Gnome::Gtk4::Grid;

#constant ConfigPath = '/Config/variables.yaml';

constant ListView = GnomeTools::Gtk::ListView;
#constant Dialog = GnomeTools::Gtk::Dialog;
constant Statusbar = GnomeTools::Gtk::Statusbar;

constant Entry = Gnome::Gtk4::Entry;
constant Label = Gnome::Gtk4::Label;
constant Grid = Gnome::Gtk4::Grid;
constant Button = Gnome::Gtk4::Button;
constant Box = Gnome::Gtk4::Box;
constant Image = Gnome::Gtk4::Image;

constant EDIT_WIDTH = 500;
constant EDIT_HEIGHT = 1000;
#constant EDIT_WIDTH_CHARS = 80;

#has SessionManager::Variables $!variables;
has ListView $!variables-view;
has Grid $!dialog-grid;
has Entry $!entry-variable-name;
has Entry $!entry-variable-spec;
has Statusbar $!statusbar;

#-------------------------------------------------------------------------------
submethod new ( |c --> SessionManager::Gui::EditVariableGrid ) {
  self.new-grid(|c);
}

#-------------------------------------------------------------------------------
submethod BUILD ( ) {

  # When the data is loaded, the $!variables does not have to be initialized
  # Just only when other methods need to be called there.
  #$!variables .= new;

  my SessionManager::Config $config .= instance;
  $config.theme.add-css-class( self, 'edit-grid');

  my &addc = $SessionManager::Gui::EditTools::add-content2.assuming(
    self, *
  );

  my Int $row = 0;
  addc( $row++, make-title('Variables'));
  addc( $row++, make-vertical-space);
  addc( $row++, self!dialog-grid);
  addc( $row++, $!statusbar .= new);
  addc( $row++, self!button-row);
  addc( $row++, make-vertical-space);
  addc( $row++, $!variables-view = self!list-view);
}

#-------------------------------------------------------------------------------
method !list-view ( --> ListView ) {
  with my ListView $variables-view .= new(:!multi-select) {
    .set-setup( self, 'setup-item');
    .set-bind( self, 'bind-item');
#    .set-unbind( self, 'unbind-item');
    .set-teardown( self, 'teardown-item');

    .set-selection-changed( self, 'selection-changed');
    my SessionManager::Variables $v .= new;
    .append($v.get-variables.sort: {$^a.lc leg $^b.lc});
#    .append($!variables.get-variables[^2]);

    # Select the first one
    .set-selection(0);
    .set-size-request( EDIT_WIDTH, EDIT_HEIGHT);
  }

  $variables-view
}

#-------------------------------------------------------------------------------
method !refresh-list-view ( ListView $variables-view ) {
  with $variables-view {
    my UInt $n = .get-n-items;
    .splice( 0, $n);

    my SessionManager::Variables $v .= new;
    .append($v.get-variables.sort: {$^a.lc leg $^b.lc});

    # Select the first one
    .set-selection(0);
    .set-size-request( EDIT_WIDTH, EDIT_HEIGHT);
  }

  $variables-view
}

#-------------------------------------------------------------------------------
method !dialog-grid ( --> Grid ) {
  my Grid $dialog-grid .= new-grid;
  my Int $row = 0;
#`{{
  with my Label $name-label .= new-label {
    .set-text('Variable name');
  }

  .attach( $name-label, 0, 0, 1, 1);
  .attach( $!entry-variable-name, 1, 0, 1, 1);
}}

  #NOTE Issue #6711: 'Cannot use .assume on multis';
  # Proper way to do it with multis;
  #   # in class SessionManager::Gui::EditTools
  #   our $ln = multi sub ln($a,$b,$c) {
  #               dd $a,$b,$c
  #             }; # save candidate in $ln
  #   my &ln1 = $ln.assuming("ab",*);
  #   ln1("foo","bar");
  # -->    "ab"
  #        "foo"
  #        "bar"
  my &addc = $SessionManager::Gui::EditTools::add-content1.assuming(
    $dialog-grid, *
  );

#  my Label $l = make-label( :width(16), :label-text('Variable name'));
  $!entry-variable-name = make-entry;
  addc( $row++, 'Variable name', $!entry-variable-name);

#`{{
  with my Label $spec-label .= new-label {
    .set-text('Specification');
  }
  .attach( $spec-label, 0, 1, 1, 1);
  .attach( $!entry-variable-spec, 1, 1, 1, 1);
}}
#  $l = make-label( :width(16), :label-text('Specification'));
  $!entry-variable-spec = make-entry;
  addc( $row++, 'Specification', $!entry-variable-spec);

  $dialog-grid
}

#-------------------------------------------------------------------------------
method variable-add ( ) {
  $!statusbar.set-status('');
  my SessionManager::Variables $v .= new;

  my Str $variable = $!entry-variable-name.get-text;
  if !$variable {
    $!statusbar.set-status("No variable name");
  }

  elsif ?$v.get-variable($variable) {
    $!statusbar.set-status("Name '$variable' already defined");
  }

  else {
#    my $original-pos = $!variables-view.get-selection(:get-positions)[0];
    my Str $spec = $!entry-variable-spec.get-text;
    $v.add-variable( $variable, $spec);
    $!statusbar.set-status("Variable '$variable' added with '$spec'");
    self!refresh-list-view($!variables-view);
#    $!variables-view.splice( $original-pos, 0, $variable);
  }
}

#-------------------------------------------------------------------------------
method variable-rename ( ) {
  $!statusbar.set-status('');
  my SessionManager::Variables $v .= new;

  my Str $variable = $!entry-variable-name.get-text;
  if !$variable {
    $!statusbar.set-status("No variable name");
  }

  elsif ?$v.get-variable($variable) {
    $!statusbar.set-status("Name '$variable' already defined");
  }

  else {
    # Change the entry in the listview, returns array of possible selections
    my Str $original-name = $!variables-view.get-selection()[0];

    # Rename the use of the variable in the variables hash.
    $v.rename-variable( $original-name, $variable);

    # Rename the use of the variable in the actions list.
    my SessionManager::Actions $actions .= new;
    $actions.subst-vars( $original-name, $variable);

    # Change the row in the listview
    my UInt $original-pos = $!variables-view.get-selection(:get-positions)[0];
    $!variables-view.splice( $original-pos, 1, $variable);
    $!statusbar.set-status("Renamed successfully everything");
  }
}

#-------------------------------------------------------------------------------
method variable-modify ( ) {
  $!statusbar.set-status('');
  my SessionManager::Variables $v .= new;

  my Str $variable = $!entry-variable-name.get-text;
  if !$variable {
    $!statusbar.set-status("No variable name specified");
  }

  elsif !$v.get-variable($variable) {
    $!statusbar.set-status("Name '$variable' not existing");
  }

  else {
    # Change the row in the listview
    my $original-pos = $!variables-view.get-selection(:get-positions)[0];
    if $original-pos.defined {
      my Str $variable-spec = $!entry-variable-spec.get-text;
      $v.set-variable( $variable, $variable-spec);

      $!variables-view.splice( $original-pos, 1, $variable);
      $!statusbar.set-status("Variable $variable modified to '$variable-spec'");
note "$?LINE $variable, $original-pos";
    }

    else {
      $!statusbar.set-status("A variable must be selected before modifying");
    }
  }
}


#-------------------------------------------------------------------------------
method variable-delete ( ) {
  $!statusbar.set-status('');
  my SessionManager::Variables $v .= new;

  my Str $variable = $!entry-variable-name.get-text;
  if !$variable {
    $!statusbar.set-status("No variable name");
  }

  elsif !$v.get-variable($variable) {
    $!statusbar.set-status("Name '$variable' not defined");
  }
  
  elsif self.check-variable-inuse($variable) {
    $!statusbar.set-status("Variable '$variable' is still in use");
  }

  else {
    my $original-pos = $!variables-view.get-selection(:get-positions)[0];
 note "$?LINE $variable, ", $original-pos//'-';
   if $original-pos.defined {
      $!variables-view.splice( $original-pos, 1);
      $v.remove-variable($variable);
      $!statusbar.set-status("Variable '$variable' removed");
    }

    else {
      $!statusbar.set-status('A variable must be selected before deleting');
    }
  }
}

#-------------------------------------------------------------------------------
method variable-save ( ) {
  SessionManager::Variables.new.save;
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
      .register-signal( self, 'variable-add', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Rename');
      .register-signal( self, 'variable-rename', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Modify');
      .register-signal( self, 'variable-modify', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Delete');
      .register-signal( self, 'variable-delete', 'clicked');
    }
    .append($button);

    with $button .= new-button {
      .set-label('Save');
      .register-signal( self, 'variable-save', 'clicked');
    }
    .append($button);
  }

  $button-row
}

#-------------------------------------------------------------------------------
method setup-item ( ) {
  my Label $name = make-label();
  my Label $value = make-label();
  my Image $used = make-image();

  with my Grid $grid .= new-grid {
    .attach( $used, 0, 0, 2, 2);
    .attach( $name, 2, 0, 1, 1);
    .attach( $value, 2, 1, 1, 1);

    .set-size-request( EDIT_WIDTH, -1);
  }

  $grid;
}

#-------------------------------------------------------------------------------
method bind-item ( Gnome::Gtk4::Grid() $grid, Str $name ) {
  my SessionManager::Variables $v .= new;
  my Str $value = $v.substitute-vars($v.get-variable($name));
  set-text-at( 2, 0, $name, $grid);
  set-text-at( 2, 1, $value, $grid);

  my Bool $name-inuse = self.check-variable-inuse($name);
  set-image-at( 0, 0, 'green', $name-inuse, $grid);
}

#-------------------------------------------------------------------------------
method check-variable-inuse ( Str:D $name --> Bool ) {
  # Check if variable is used in the variables store
  my SessionManager::Variables $v .= new;
  my Bool $name-inuse = $v.is-var-in-use($name);

  # If variable is not in use in the variable store, check the
  # use of it in the actions store.
  if !$name-inuse {
    my SessionManager::Actions $actions .= new;
    $name-inuse = $actions.is-var-in-use($name);

    # If variable is not in use in the actions store, check the
    # use of it in the sessions store.
    if !$name-inuse {
      my SessionManager::Sessions $sessions .= new;
      $name-inuse = $sessions.is-var-in-use($name);
    }
  }

  $name-inuse
}

#-------------------------------------------------------------------------------
#method unbind-item

#-------------------------------------------------------------------------------
method teardown-item ( Gnome::Gtk4::Grid() $grid ) {
  $grid.clear-object;
}

#-------------------------------------------------------------------------------
method selection-changed ( UInt $pos, @selections ) {
  my Str $name = @selections[0];
  $!entry-variable-name.set-text($name);
  my SessionManager::Variables $v .= new;
  my Str $value = $v.get-variable($name);
  $!entry-variable-spec.set-text($value);
}


=finish
#-------------------------------------------------------------------------------
method make-label ( --> Label ) {
  with my Label $label .= new-label {
    .set-halign(GTK_ALIGN_START);
    .set-justify(GTK_JUSTIFY_LEFT);
    .set-hexpand(True);
    .set-wrap(True);
    .set-wrap-mode(PANGO_WRAP_WORD);
    .set-max-width-chars(EDIT_WIDTH-CHARS);
  }

  $label
}

#-------------------------------------------------------------------------------
method make-entry ( --> Entry ) {
  with my Entry $entry .= new-entry {
    .set-halign(GTK_ALIGN_FILL);
    .set-hexpand(True);
#    .set-wrap(True);
#    .set-wrap-mode(PANGO_WRAP_WORD);
#    .set-max-width-chars(EDIT_WIDTH-CHARS);
  }

  $entry
}

#-------------------------------------------------------------------------------
method make-image ( --> Image ) {
  with my Image $image .= new-image {
    .set-size-request( 40, 40);
    .set-margin-end(10);
  }

  $image
}

#-------------------------------------------------------------------------------
method set-text-at ( Int $row, Int $col, Str $text, Gnome::Gtk4::Grid $grid ) {
  my Label() $label = $grid.get-child-at( $row, $col);
  $label.set-text($text);
}

#-------------------------------------------------------------------------------
method set-image-at (
  Int $row, Int $col, Str $color, Str $name,
  Bool $name-inuse, Gnome::Gtk4::Grid $grid
) {
  my Str $on-off = $name-inuse ?? 'on' !! 'off';
  my Image() $used = $grid.get-child-at( $row, $col);
  my Str $resource = $color ~ '-' ~ $on-off ~ '-256.png';
  $used.set-from-file(%?RESOURCES{$resource});
}
