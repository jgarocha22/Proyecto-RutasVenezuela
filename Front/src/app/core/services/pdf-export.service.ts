import { Injectable } from '@angular/core';
import { jsPDF } from 'jspdf';
import autoTable from 'jspdf-autotable';

export interface PdfColumn<T> {
  header: string;
  value: (row: T) => string | number;
}

@Injectable({ providedIn: 'root' })
export class PdfExportService {
  exportarTabla<T>(
    titulo: string,
    subtitulo: string,
    columns: PdfColumn<T>[],
    rows: T[],
    filename: string,
  ): void {
    const doc = new jsPDF({
      orientation: columns.length > 6 ? 'landscape' : 'portrait',
      unit: 'mm',
      format: 'a4',
    });

    const fecha = new Date().toLocaleString('es-VE', {
      dateStyle: 'medium',
      timeStyle: 'short',
    });

    doc.setFontSize(16);
    doc.setTextColor(15, 23, 42);
    doc.text(`RutasVenezuela · ${titulo}`, 14, 16);

    doc.setFontSize(10);
    doc.setTextColor(100, 116, 139);
    doc.text(`${subtitulo}  |  Generado: ${fecha}  |  Registros: ${rows.length}`, 14, 23);

    const head = [columns.map((c) => c.header)];
    const body = rows.map((row) => columns.map((c) => String(c.value(row))));

    autoTable(doc, {
      head,
      body,
      startY: 28,
      styles: {
        fontSize: 8.5,
        cellPadding: 2.5,
      },
      headStyles: {
        fillColor: [0, 92, 187],
        textColor: 255,
        fontStyle: 'bold',
      },
      alternateRowStyles: {
        fillColor: [248, 250, 252],
      },
      didDrawPage: () => {
        const pageCount = doc.getNumberOfPages();
        const pageSize = doc.internal.pageSize;
        const pageHeight = pageSize.height ?? pageSize.getHeight();
        doc.setFontSize(8);
        doc.setTextColor(148, 163, 184);
        doc.text(`RutasVenezuela · Página ${pageCount}`, 14, pageHeight - 8);
      },
    });

    doc.save(filename);
  }
}
