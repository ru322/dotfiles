{ lib, pkgs, ... }:

let
  writerMimeTypes = [
    "application/msword"
    "application/msword-template"
    "application/vnd.ms-word"
    "application/vnd.ms-word.document.macroEnabled.12"
    "application/vnd.ms-word.template.macroEnabled.12"
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
    "application/vnd.oasis.opendocument.text"
    "application/vnd.oasis.opendocument.text-flat-xml"
    "application/vnd.oasis.opendocument.text-master"
    "application/vnd.oasis.opendocument.text-master-template"
    "application/vnd.oasis.opendocument.text-template"
    "application/vnd.oasis.opendocument.text-web"
    "application/vnd.sun.xml.writer"
    "application/vnd.sun.xml.writer.global"
    "application/vnd.sun.xml.writer.template"
    "application/vnd.apple.pages"
    "application/x-iwork-pages-sffpages"
    "application/vnd.ms-works"
    "application/wps-office.wps"
    "application/wps-office.wpt"
    "application/vnd.wordperfect"
    "application/x-abiword"
    "application/x-hwp"
    "application/rtf"
    "text/rtf"
  ];
  calcMimeTypes = [
    "application/vnd.ms-excel"
    "application/vnd.ms-excel.addin.macroEnabled.12"
    "application/vnd.ms-excel.sheet.binary.macroEnabled.12"
    "application/vnd.ms-excel.sheet.macroEnabled.12"
    "application/vnd.ms-excel.template.macroEnabled.12"
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
    "application/vnd.oasis.opendocument.spreadsheet"
    "application/vnd.oasis.opendocument.spreadsheet-flat-xml"
    "application/vnd.oasis.opendocument.spreadsheet-template"
    "application/vnd.oasis.opendocument.chart"
    "application/vnd.oasis.opendocument.chart-template"
    "application/vnd.sun.xml.calc"
    "application/vnd.sun.xml.calc.template"
    "application/vnd.apple.numbers"
    "application/x-iwork-numbers-sffnumbers"
    "application/wps-office.et"
    "application/wps-office.ett"
    "application/x-gnumeric"
    "text/csv"
    "text/tab-separated-values"
    "text/spreadsheet"
  ];
  impressMimeTypes = [
    "application/vnd.ms-powerpoint"
    "application/vnd.ms-powerpoint.presentation.macroEnabled.12"
    "application/vnd.ms-powerpoint.slide.macroEnabled.12"
    "application/vnd.ms-powerpoint.slideshow.macroEnabled.12"
    "application/vnd.ms-powerpoint.template.macroEnabled.12"
    "application/vnd.openxmlformats-officedocument.presentationml.presentation"
    "application/vnd.openxmlformats-officedocument.presentationml.slide"
    "application/vnd.openxmlformats-officedocument.presentationml.slideshow"
    "application/vnd.openxmlformats-officedocument.presentationml.template"
    "application/vnd.oasis.opendocument.presentation"
    "application/vnd.oasis.opendocument.presentation-flat-xml"
    "application/vnd.oasis.opendocument.presentation-template"
    "application/vnd.sun.xml.impress"
    "application/vnd.sun.xml.impress.template"
    "application/vnd.apple.keynote"
    "application/x-iwork-keynote-sffkey"
    "application/wps-office.dps"
    "application/wps-office.dpt"
  ];
  drawMimeTypes = [
    "application/vnd.visio"
    "application/vnd.ms-visio.drawing.main+xml"
    "application/vnd.ms-visio.drawing.macroEnabled.main+xml"
    "application/vnd.ms-visio.stencil.main+xml"
    "application/vnd.ms-visio.stencil.macroEnabled.main+xml"
    "application/vnd.ms-visio.template.main+xml"
    "application/vnd.ms-visio.template.macroEnabled.main+xml"
    "application/vnd.ms-publisher"
    "application/vnd.oasis.opendocument.graphics"
    "application/vnd.oasis.opendocument.graphics-flat-xml"
    "application/vnd.oasis.opendocument.graphics-template"
    "application/vnd.sun.xml.draw"
    "application/vnd.sun.xml.draw.template"
  ];
  baseMimeTypes = [
    "application/vnd.oasis.opendocument.database"
    "application/vnd.oasis.opendocument.base"
    "application/vnd.sun.xml.base"
  ];
  mathMimeTypes = [
    "application/vnd.oasis.opendocument.formula"
    "application/vnd.oasis.opendocument.formula-template"
    "application/vnd.sun.xml.math"
  ];
in
{
  home.packages = [ pkgs.libreoffice ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      lib.genAttrs writerMimeTypes (_: [ "writer.desktop" ])
      // lib.genAttrs calcMimeTypes (_: [ "calc.desktop" ])
      // lib.genAttrs impressMimeTypes (_: [ "impress.desktop" ])
      // lib.genAttrs drawMimeTypes (_: [ "draw.desktop" ])
      // lib.genAttrs baseMimeTypes (_: [ "base.desktop" ])
      // lib.genAttrs mathMimeTypes (_: [ "math.desktop" ]);
  };
}
