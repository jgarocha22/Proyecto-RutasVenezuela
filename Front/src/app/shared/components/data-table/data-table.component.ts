import { DatePipe, DecimalPipe } from '@angular/common';
import {
  Component,
  computed,
  effect,
  input,
  output,
  signal,
  viewChild,
} from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSort, MatSortModule } from '@angular/material/sort';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';

export type BadgeTone = 'primary' | 'success' | 'warn' | 'danger' | 'neutral';

export interface TableColumn<T = Record<string, unknown>> {
  key: string;
  label: string;
  type?: 'text' | 'number' | 'boolean' | 'date' | 'datetime' | 'currency' | 'badge';
  sortable?: boolean;
  align?: 'left' | 'center' | 'right';
  format?: (row: T) => string;
  badgeTone?: (row: T) => BadgeTone;
  trueLabel?: string;
  falseLabel?: string;
}

@Component({
  selector: 'app-data-table',
  imports: [
    DatePipe,
    DecimalPipe,
    MatTableModule,
    MatPaginatorModule,
    MatSortModule,
    MatFormFieldModule,
    MatInputModule,
    MatIconModule,
    MatButtonModule,
    MatTooltipModule,
    MatProgressBarModule,
  ],
  templateUrl: './data-table.component.html',
  styleUrl: './data-table.component.scss',
})
export class DataTableComponent<T extends object = Record<string, unknown>> {
  readonly data = input<T[]>([]);
  readonly columns = input.required<TableColumn<T>[]>();
  readonly loading = input<boolean>(false);
  readonly showSearch = input<boolean>(true);
  readonly showActions = input<boolean>(true);
  readonly showView = input<boolean>(false);
  readonly showEdit = input<boolean>(true);
  readonly showDelete = input<boolean>(true);
  readonly searchPlaceholder = input<string>('Buscar por cualquier columna...');
  readonly emptyMessage = input<string>('No hay registros para mostrar.');
  readonly pageSize = input<number>(10);
  readonly pageSizeOptions = input<number[]>([5, 10, 25, 50]);

  readonly edit = output<T>();
  readonly delete = output<T>();
  readonly view = output<T>();
  readonly filteredDataChange = output<T[]>();

  readonly searchTerm = signal('');

  private readonly paginator = viewChild(MatPaginator);
  private readonly sort = viewChild(MatSort);

  readonly dataSource = new MatTableDataSource<T>([]);

  readonly hasAnyAction = computed(
    () => this.showActions() && (this.showView() || this.showEdit() || this.showDelete()),
  );

  readonly displayedColumns = computed(() => {
    const cols = this.columns().map((c) => c.key);
    return this.hasAnyAction() ? [...cols, 'acciones'] : cols;
  });

  readonly totalRecords = computed(() => this.data().length);

  constructor() {
    this.dataSource.filterPredicate = (row: T, filter: string): boolean => {
      const normalizedFilter = filter.trim().toLowerCase();
      if (!normalizedFilter) return true;

      return this.columns().some((col) => {
        const text = this.getSearchableText(row, col).toLowerCase();
        return text.includes(normalizedFilter);
      });
    };

    this.dataSource.sortingDataAccessor = (row: T, sortHeaderId: string): string | number => {
      const col = this.columns().find((c) => c.key === sortHeaderId);
      const raw = this.getRawValue(row, sortHeaderId);

      if (col?.format) {
        return col.format(row).toLowerCase();
      }
      if (raw === null || raw === undefined) {
        return '';
      }
      if (typeof raw === 'number') {
        return raw;
      }
      if (typeof raw === 'boolean') {
        return raw ? 1 : 0;
      }
      if (col?.type === 'number' || col?.type === 'currency') {
        const num = Number(raw);
        return Number.isNaN(num) ? 0 : num;
      }
      return String(raw).toLowerCase();
    };

    effect(() => {
      const pag = this.paginator();
      if (pag && this.dataSource.paginator !== pag) {
        this.dataSource.paginator = pag;
      }
    });

    effect(() => {
      const srt = this.sort();
      if (srt && this.dataSource.sort !== srt) {
        this.dataSource.sort = srt;
      }
    });

    effect(() => {
      const rows = this.data();
      this.dataSource.data = rows;
      if (this.dataSource.paginator) {
        this.dataSource.paginator.firstPage();
      }
      this.filteredDataChange.emit(this.dataSource.filteredData);
    });

    effect(() => {
      const term = this.searchTerm().trim().toLowerCase();
      this.dataSource.filter = term;
      if (this.dataSource.paginator) {
        this.dataSource.paginator.firstPage();
      }
      this.filteredDataChange.emit(this.dataSource.filteredData);
    });
  }

  onSearchInput(value: string): void {
    this.searchTerm.set(value);
  }

  clearSearch(): void {
    this.searchTerm.set('');
  }

  getRawValue(row: T, key: string): unknown {
    const parts = key.split('.');
    let current: unknown = row;
    for (const part of parts) {
      if (current === null || current === undefined || typeof current !== 'object') {
        return undefined;
      }
      current = (current as Record<string, unknown>)[part];
    }
    return current;
  }

  getBooleanValue(row: T, col: TableColumn<T>): boolean {
    return Boolean(this.getRawValue(row, col.key));
  }

  getNumberValue(row: T, col: TableColumn<T>): number | null {
    const raw = this.getRawValue(row, col.key);
    if (raw === null || raw === undefined || raw === '') return null;
    const num = Number(raw);
    return Number.isNaN(num) ? null : num;
  }

  getDateValue(row: T, col: TableColumn<T>): string | number | Date | null {
    const raw = this.getRawValue(row, col.key);
    if (raw === null || raw === undefined || raw === '') return null;
    if (raw instanceof Date || typeof raw === 'string' || typeof raw === 'number') {
      return raw;
    }
    return null;
  }

  getBadgeTone(row: T, col: TableColumn<T>): BadgeTone {
    if (col.badgeTone) {
      return col.badgeTone(row);
    }
    const raw = String(this.getRawValue(row, col.key) ?? '').toLowerCase();
    if (['disponible', 'activa', 'activo', 'bueno', 'confirmado', 'canjeado', 'resuelto'].includes(raw)) {
      return 'success';
    }
    if (['en_restauracion', 'en_mantenimiento', 'regular', 'preliminar', 'emitido'].includes(raw)) {
      return 'warn';
    }
    if (
      [
        'cerrado_permanentemente',
        'clausurado_temporalmente',
        'fuera_de_servicio',
        'critico',
        'deteriorado',
        'cancelado',
        'vencido',
      ].includes(raw)
    ) {
      return 'danger';
    }
    return 'neutral';
  }

  private getSearchableText(row: T, col: TableColumn<T>): string {
    if (col.format) {
      return col.format(row);
    }
    const raw = this.getRawValue(row, col.key);
    if (raw === null || raw === undefined) return '';
    if (col.type === 'boolean') {
      return raw ? (col.trueLabel ?? 'Sí') : (col.falseLabel ?? 'No');
    }
    return String(raw);
  }
}
