const fs = require('node:fs');
const path = require('node:path');
const { execSync } = require('node:child_process');
const { marked } = require('marked');

const CHROME_PATH = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';

// Estilo limpio, sobrio y sencillo SIN líneas de división (sin <hr> ni bordes decorativos en títulos)
const SIMPLE_CSS = `
  @page {
    size: letter;
    margin: 15mm 16mm 15mm 16mm;
    @bottom-right {
      content: counter(page);
      font-size: 8.5pt;
      color: #64748b;
    }
  }

  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    color: #1a1a1a;
    line-height: 1.45;
    font-size: 9.5pt;
    margin: 0;
    padding: 0;
  }

  h1 {
    font-size: 15pt;
    font-weight: 700;
    color: #111827;
    text-align: center;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin-top: 0;
    margin-bottom: 10px;
  }

  h2 {
    font-size: 11.5pt;
    font-weight: 700;
    color: #1f2937;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin-top: 14px;
    margin-bottom: 6px;
    page-break-after: avoid;
  }

  h3 {
    font-size: 10pt;
    font-weight: 600;
    color: #374151;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin-top: 10px;
    margin-bottom: 4px;
    page-break-after: avoid;
  }

  p {
    margin-top: 3px;
    margin-bottom: 6px;
    text-align: justify;
  }

  ul, ol {
    margin-top: 3px;
    margin-bottom: 6px;
    padding-left: 20px;
  }

  li {
    margin-bottom: 3px;
  }

  hr {
    display: none !important;
    visibility: hidden !important;
    height: 0 !important;
    margin: 0 !important;
    padding: 0 !important;
    border: none !important;
  }

  table {
    width: 100%;
    border-collapse: collapse;
    margin-top: 6px;
    margin-bottom: 10px;
    font-size: 8pt;
    page-break-inside: avoid;
  }

  th {
    background-color: #f1f5f9;
    color: #0f172a;
    font-weight: 600;
    text-align: left;
    padding: 5px 8px;
    border: 1px solid #cbd5e1;
  }

  td {
    padding: 4px 8px;
    border: 1px solid #e2e8f0;
    vertical-align: top;
  }

  tr:nth-child(even) td {
    background-color: #f8fafc;
  }

  code {
    font-family: Consolas, "Courier New", monospace;
    font-size: 8pt;
    background-color: #f1f5f9;
    padding: 1px 3px;
    border-radius: 2px;
    color: #1e293b;
  }

  pre {
    background-color: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 4px;
    padding: 6px 10px;
    font-family: Consolas, "Courier New", monospace;
    font-size: 7.8pt;
    overflow-x: auto;
    white-space: pre-wrap;
    word-break: break-all;
    margin-top: 4px;
    margin-bottom: 8px;
    page-break-inside: avoid;
  }

  pre code {
    background: none;
    padding: 0;
    color: #1e293b;
  }

  img {
    max-width: 100%;
    height: auto;
    border-radius: 4px;
    border: 1px solid #94a3b8;
    margin: 6px auto;
    display: block;
    page-break-inside: avoid;
  }
`;

// Estilo calibrado para Prácticas 13 y 14 (3 a 4 páginas, capturas amplias y texto 100% legible)
const PRACTICA_13_14_CSS = `
  @page {
    size: letter;
    margin: 11mm 13mm 11mm 13mm;
    @bottom-right {
      content: counter(page);
      font-size: 8pt;
      color: #64748b;
    }
  }

  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    color: #1a1a1a;
    line-height: 1.33;
    font-size: 8.6pt;
    margin: 0;
    padding: 0;
  }

  h1 {
    font-size: 13pt;
    font-weight: 700;
    color: #111827;
    text-align: center;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin: 0 0 4px 0;
  }

  h2 {
    font-size: 9.8pt;
    font-weight: 700;
    color: #1f2937;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin: 7px 0 2px 0;
    page-break-after: avoid;
  }

  h3 {
    font-size: 8.8pt;
    font-weight: 600;
    color: #374151;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin: 5px 0 2px 0;
    page-break-after: avoid;
  }

  p {
    margin: 2px 0 4px 0;
    text-align: justify;
  }

  ul, ol {
    margin: 2px 0 4px 0;
    padding-left: 17px;
  }

  li {
    margin-bottom: 2px;
  }

  hr {
    display: none !important;
    visibility: hidden !important;
    height: 0 !important;
    margin: 0 !important;
    padding: 0 !important;
    border: none !important;
  }

  table {
    width: 100%;
    border-collapse: collapse;
    margin: 3px 0 5px 0;
    font-size: 7.2pt;
    page-break-inside: avoid;
  }

  th {
    background-color: #f1f5f9;
    color: #0f172a;
    font-weight: 600;
    text-align: left;
    padding: 2.5px 5px;
    border: 1px solid #cbd5e1;
  }

  td {
    padding: 2px 5px;
    border: 1px solid #e2e8f0;
    vertical-align: top;
  }

  tr:nth-child(even) td {
    background-color: #f8fafc;
  }

  code {
    font-family: Consolas, monospace;
    font-size: 7.4pt;
    background-color: #f1f5f9;
    padding: 1px 2px;
    border-radius: 2px;
    color: #1e293b;
  }

  pre {
    background-color: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 3px;
    padding: 3px 6px;
    font-family: Consolas, monospace;
    font-size: 7.0pt;
    margin: 2px 0 4px 0;
    page-break-inside: avoid;
  }

  pre code {
    background: none;
    padding: 0;
    color: #1e293b;
  }

  img {
    width: 98%;
    max-height: 330px;
    object-fit: contain;
    border-radius: 4px;
    border: 1px solid #94a3b8;
    display: block;
    margin: 3px auto;
  }
`;

// Estilo calibrado para Plan Maestro de Mejoras y Rubrica (11 paginas: 1 portada + 10 contenido)
const PLAN_MEJORAS_CSS = `
  @page {
    size: letter;
    margin: 13mm 15mm 13mm 15mm;
    @bottom-right {
      content: counter(page);
      font-size: 9pt;
      color: #64748b;
    }
  }

  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    color: #1a1a1a;
    line-height: 1.45;
    font-size: 10pt;
    margin: 0;
    padding: 0;
  }

  h1 {
    font-size: 15pt;
    font-weight: 700;
    color: #111827;
    text-align: center;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin: 0 0 10px 0;
  }

  h2 {
    font-size: 12pt;
    font-weight: 700;
    color: #1f2937;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin: 14px 0 6px 0;
    page-break-after: avoid;
  }

  h3 {
    font-size: 10.5pt;
    font-weight: 600;
    color: #374151;
    border: none !important;
    border-bottom: none !important;
    padding: 0;
    margin: 9px 0 4px 0;
    page-break-after: avoid;
  }

  p {
    margin: 3px 0 6px 0;
    text-align: justify;
  }

  ul, ol {
    margin: 3px 0 6px 0;
    padding-left: 20px;
  }

  li {
    margin-bottom: 3px;
  }

  hr {
    display: none !important;
    visibility: hidden !important;
    height: 0 !important;
    margin: 0 !important;
    padding: 0 !important;
    border: none !important;
  }

  table {
    width: 100%;
    border-collapse: collapse;
    margin: 6px 0 10px 0;
    font-size: 8.5pt;
    page-break-inside: avoid;
  }

  th {
    background-color: #f1f5f9;
    color: #0f172a;
    font-weight: 600;
    text-align: left;
    padding: 5px 7px;
    border: 1px solid #cbd5e1;
  }

  td {
    padding: 4px 7px;
    border: 1px solid #e2e8f0;
    vertical-align: top;
  }

  tr:nth-child(even) td {
    background-color: #f8fafc;
  }

  code {
    font-family: Consolas, monospace;
    font-size: 8.5pt;
    background-color: #f1f5f9;
    padding: 1px 3px;
    border-radius: 2px;
    color: #1e293b;
  }

  pre {
    background-color: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 3px;
    padding: 6px 9px;
    font-family: Consolas, monospace;
    font-size: 8.2pt;
    margin: 4px 0 7px 0;
    page-break-inside: avoid;
  }

  pre code {
    background: none;
    padding: 0;
    color: #1e293b;
  }
`;

function convertMdToPdf(mdRelativePath, pdfRelativePath, customStyleType = 'simple') {
  const rootDir = path.resolve(__dirname, '../..');
  const mdPath = path.resolve(rootDir, mdRelativePath);
  const pdfPath = path.resolve(rootDir, pdfRelativePath);

  if (!fs.existsSync(mdPath)) {
    console.error(`Error: Archivo Markdown no encontrado: ${mdPath}`);
    return false;
  }

  console.log(`Leyendo: ${mdPath}`);
  let mdContent = fs.readFileSync(mdPath, 'utf8');

  // 1. Eliminar cualquier línea horizontal de división (--- o *** o ___ en líneas solas)
  mdContent = mdContent.replace(/^[\t ]*[-*_]{3,}[\t ]*$/gm, '');

  // 2. Eliminar emojis y caracteres pictográficos para formato técnico formal
  mdContent = mdContent.replace(/[\u{1F300}-\u{1FAFF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}\u{1F1E0}-\u{1F1FF}\u{1F000}-\u{1F02F}\u{1F0A0}-\u{1F0FF}\u{1F680}-\u{1F6FF}\u{1F600}-\u{1F64F}\u{2300}-\u{23FF}\u{2B50}\u{20E3}\u{FE0F}]/ug, '');

  // 2.1 Reemplazar flechas y expresiones LaTeX sin renderizar por texto limpio
  mdContent = mdContent
    .replace(/\$\s*\\rightarrow\s*\$/g, ' → ')
    .replace(/\\rightarrow/g, ' → ')
    .replace(/\$V\(G\)\$/g, 'V(G)')
    .replace(/\$(\d+)\\,\\text\{m\/s\}\^2\$/g, '$1 m/s²')
    .replace(/\$(\d+(?:\.\d+)?)\\,\\text\{s\}\$/g, '$1 s')
    .replace(/\$(\d+(?:\.\d+)?)\\,\\text\{kg\}\$/g, '$1 kg')
    .replace(/\$>\s*(\d+)\$/g, '> $1')
    .replace(/\$<\s*(\d+)\$/g, '< $1');

  // 3. Convertir diagramas de Mermaid a texto formateado limpio
  const sanitizedMd = mdContent.replace(/```mermaid([\s\S]*?)```/g, (match, p1) => {
    return `<pre><code>[DIAGRAMA DE ARQUITECTURA / FLUJO]\n${p1.trim()}</code></pre>`;
  });

  const htmlBody = marked.parse(sanitizedMd);
  let selectedCss = SIMPLE_CSS;
  if (customStyleType === 'plan') {
    selectedCss = PLAN_MEJORAS_CSS;
  } else if (customStyleType === 'practica13') {
    selectedCss = PRACTICA_13_14_CSS;
  }

  const fullHtml = `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <title>${path.basename(pdfRelativePath, '.pdf')}</title>
  <style>
    ${selectedCss}
  </style>
</head>
<body>
  ${htmlBody}
</body>
</html>`;

  const tempHtmlPath = path.resolve(rootDir, `temp_${Date.now()}.html`);
  fs.writeFileSync(tempHtmlPath, fullHtml, 'utf8');

  console.log(`Generando PDF limpio y legible: ${pdfPath}`);
  const cmd = `powershell -Command "Start-Process -FilePath '${CHROME_PATH}' -ArgumentList '--headless --disable-gpu --no-pdf-header-footer --print-to-pdf=\\"${pdfPath}\\" \\"${tempHtmlPath}\\"' -Wait"`;
  
  try {
    execSync(cmd, { stdio: 'inherit' });
    if (fs.existsSync(tempHtmlPath)) {
      fs.unlinkSync(tempHtmlPath);
    }

    if (fs.existsSync(pdfPath)) {
      const stats = fs.statSync(pdfPath);
      const pdfBytes = fs.readFileSync(pdfPath, 'latin1');
      const matches = pdfBytes.match(/\/Type\s*\/Page[^s]/g);
      const pageCount = matches ? matches.length : 'desc';
      console.log(`PDF Generado con Exito: ${pdfPath} (${(stats.size / 1024).toFixed(1)} KB, ${pageCount} paginas)`);
      return true;
    } else {
      console.error(`Fallo: El PDF no fue creado en ${pdfPath}`);
      return false;
    }
  } catch (err) {
    console.error(`Error al ejecutar Chrome headless: ${err.message}`);
    if (fs.existsSync(tempHtmlPath)) fs.unlinkSync(tempHtmlPath);
    return false;
  }
}

// Convertir Documentos
console.log('========================================================================');
console.log(' GENERADOR DE DOCUMENTOS PDF FORMALES (FORMATO LIMPIO Y LEGIBLE)');
console.log('========================================================================\n');

convertMdToPdf('PRACTICA_11_WHITE_BOX_TESTING.md', 'PRACTICA_11_WHITE_BOX_TESTING.pdf');
console.log('');
convertMdToPdf('PRACTICA_12_OPTIMIZACION_ESTRES_RESILIENCIA.md', 'PRACTICA_12_OPTIMIZACION_ESTRES_RESILIENCIA.pdf');
console.log('');
convertMdToPdf('PRACTICA_9_BD_CONECTADA_DISPOSITIVOS.md', 'PRACTICA_9_BD_CONECTADA_DISPOSITIVOS.pdf');
console.log('');
convertMdToPdf('PLAN_MEJORAS_HARDWARE_FIRMWARE.md', 'PLAN_MEJORAS_HARDWARE_FIRMWARE.pdf', 'plan');
console.log('');
convertMdToPdf('PRACTICA_13_14_AUTOMATIZACION_CI_CD.md', 'PRACTICA_13_14_AUTOMATIZACION_CI_CD.pdf', 'practica13');

console.log('\n========================================================================');
console.log(' PROCESO FINALIZADO CON EXITO');
console.log('========================================================================');
