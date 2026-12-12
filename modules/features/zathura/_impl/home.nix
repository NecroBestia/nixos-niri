{ pkgs, ... }:
{
  home.packages = [ pkgs.zathura ];
  home.file.".config/zathura/zathurarc".source = ../config/zathurarc;
}
