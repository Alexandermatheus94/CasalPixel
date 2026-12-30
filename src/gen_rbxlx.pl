#!/usr/bin/perl
use strict;
use warnings;

my $base = "/sdcard/CasalPixel/src";
my $out  = "/sdcard/CasalPixel/CasalPixel.rbxlx";

sub slurp {
	my ($f) = @_;
	open my $fh, '<', $f or die "nao abriu $f: $!";
	local $/;
	my $s = <$fh>;
	close $fh;
	return $s;
}

sub esc {
	my ($s) = @_;
	$s =~ s/&/&amp;/g;
	$s =~ s/</&lt;/g;
	$s =~ s/>/&gt;/g;
	return $s;
}

my $ref = 0;
sub nid { return "RBX" . ($ref++) }

sub prop_string {
	my ($name, $value, $ind) = @_;
	return "${ind}<string name=\"$name\">" . esc($value) . "</string>\n";
}

sub prop_source {
	my ($src, $ind) = @_;
	return "${ind}<ProtectedString name=\"Source\">" . esc($src) . "</ProtectedString>\n";
}

sub item_open {
	my ($class, $ind) = @_;
	my $id = nid();
	return "${ind}<Item class=\"$class\" referent=\"$id\">\n";
}
sub item_close { my ($ind) = @_; return "$ind</Item>\n"; }

sub module_script {
	my ($name, $file, $ind) = @_;
	my $s = item_open("ModuleScript", $ind);
	$s .= "${ind}\t<Properties>\n";
	$s .= prop_string("Name", $name, "${ind}\t\t");
	$s .= prop_source(slurp("$base/$file"), "${ind}\t\t");
	$s .= "${ind}\t</Properties>\n";
	$s .= item_close($ind);
	return $s;
}

sub script_item {
	my ($class, $name, $file, $ind, $children) = @_;
	my $s = item_open($class, $ind);
	$s .= "${ind}\t<Properties>\n";
	$s .= prop_string("Name", $name, "${ind}\t\t");
	$s .= prop_source(slurp("$base/$file"), "${ind}\t\t");
	$s .= "${ind}\t</Properties>\n";
	$s .= $children if defined $children;
	$s .= item_close($ind);
	return $s;
}

sub service {
	my ($class, $name, $ind, $children) = @_;
	my $s = item_open($class, $ind);
	$s .= "${ind}\t<Properties>\n";
	$s .= prop_string("Name", $name, "${ind}\t\t");
	$s .= "${ind}\t</Properties>\n";
	$s .= $children if defined $children;
	$s .= item_close($ind);
	return $s;
}

my $xml = <<'HEAD';
<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<External>null</External>
	<External>nil</External>
HEAD

$xml .= service("Workspace", "Workspace", "\t");
$xml .= service("Lighting", "Lighting", "\t");
$xml .= service("ReplicatedFirst", "ReplicatedFirst", "\t");

my $rs_children = "";
$rs_children .= module_script("PixelCore", "shared/PixelCore.luau", "\t\t");
$rs_children .= module_script("GameConfig", "shared/GameConfig.luau", "\t\t");
$rs_children .= module_script("Net", "shared/Net.luau", "\t\t");
$rs_children .= module_script("StreetMaps", "shared/StreetMaps.luau", "\t\t");
$xml .= service("ReplicatedStorage", "ReplicatedStorage", "\t", $rs_children);

my $server_children = "";
$server_children .= module_script("World", "server/World.luau", "\t\t");
$server_children .= module_script("State", "server/State.luau", "\t\t");
$server_children .= module_script("Economy", "server/Economy.luau", "\t\t");
$server_children .= module_script("Build", "server/Build.luau", "\t\t");
my $server_script = script_item("Script", "PixelServer", "server/init.server.luau", "\t\t", $server_children);
$xml .= service("ServerScriptService", "ServerScriptService", "\t", $server_script);

$xml .= service("ServerStorage", "ServerStorage", "\t");

my $scripts_children = "";
$scripts_children .= module_script("UiKit", "client/UiKit.luau", "\t\t\t");
$scripts_children .= module_script("JobWindow", "client/JobWindow.luau", "\t\t\t");
$scripts_children .= module_script("BuildWindow", "client/BuildWindow.luau", "\t\t\t");
my $client_script = script_item("LocalScript", "PixelClient", "client/init.client.luau", "\t\t\t", $scripts_children);
my $sps_children = $client_script;

my $sp_children = "";
$sp_children .= service("StarterPlayerScripts", "StarterPlayerScripts", "\t\t", $sps_children);
$sp_children .= service("StarterCharacterScripts", "StarterCharacterScripts", "\t\t", "");
$xml .= service("StarterPlayer", "StarterPlayer", "\t", $sp_children);

$xml .= service("StarterGui", "StarterGui", "\t");
$xml .= service("StarterPack", "StarterPack", "\t");
$xml .= service("SoundService", "SoundService", "\t");
$xml .= service("Teams", "Teams", "\t");

$xml .= "</roblox>\n";

open my $fh, '>', $out or die "nao escreveu $out: $!";
print $fh $xml;
close $fh;

my $n = 0;
$n++ while $xml =~ /<Item /g;
print "ok: $out  (" . length($xml) . " bytes, $n itens)\n";
