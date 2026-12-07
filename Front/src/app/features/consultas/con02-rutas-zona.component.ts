import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatSelectModule } from '@angular/material/select';
import { Categoria, CategoriaService } from '../../core/services/categoria.service';
import { Con02RutaZona, ConsultaService } from '../../core/services/consulta.service';
import { NotificationService } from '../../core/services/notification.service';
import { Territorio, TerritorioService } from '../../core/services/territorio.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-con02-rutas-zona',
  imports: [MatButtonModule, MatIconModule, MatFormFieldModule, MatSelectModule, DataTableComponent],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">CON-02 · Rutas por Zona y Categoría</h1>
          <p class="page-subtitle">
            Buscador de rutas filtrando por estado, municipio y categoría (con02_rutas_por_zona).
          </p>
        </div>
      </div>

      <div class="surface-card filters-bar">
        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Estado</mat-label>
          <mat-select [value]="estado()" (selectionChange)="onEstadoChange($event.value)">
            <mat-option value="">Todos</mat-option>
            @for (est of estados(); track est) {
              <mat-option [value]="est">{{ est }}</mat-option>
            }
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Municipio</mat-label>
          <mat-select [value]="municipio()" (selectionChange)="municipio.set($event.value)">
            <mat-option value="">Todos</mat-option>
            @for (mun of municipios(); track mun) {
              <mat-option [value]="mun">{{ mun }}</mat-option>
            }
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Categoría</mat-label>
          <mat-select [value]="categoria()" (selectionChange)="categoria.set($event.value)">
            <mat-option value="">Todas</mat-option>
            @for (cat of categorias(); track cat.id_categoria) {
              <mat-option [value]="cat.nombre">{{ cat.nombre }}</mat-option>
            }
          </mat-select>
        </mat-form-field>

        <button mat-flat-button color="primary" type="button" [disabled]="loading()" (click)="buscar()">
          <mat-icon>search</mat-icon>
          Buscar rutas
        </button>
      </div>

      <app-data-table
        [data]="resultados()"
        [columns]="columns"
        [loading]="loading()"
        [showActions]="false"
        searchPlaceholder="Filtrar resultados..."
        emptyMessage="No se encontraron rutas con los filtros seleccionados."
      />
    </div>
  `,
  styles: [
    `
      .filters-bar {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 14px;
        padding: 16px;
      }

      .filters-bar mat-form-field {
        min-width: 210px;
        flex: 1;
      }
    `,
  ],
})
export class Con02RutasZonaComponent implements OnInit {
  private readonly consultaService = inject(ConsultaService);
  private readonly territorioService = inject(TerritorioService);
  private readonly categoriaService = inject(CategoriaService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly territorios = signal<Territorio[]>([]);
  readonly categorias = signal<Categoria[]>([]);
  readonly resultados = signal<Con02RutaZona[]>([]);

  readonly estado = signal('');
  readonly municipio = signal('');
  readonly categoria = signal('');

  readonly estados = computed(() =>
    Array.from(new Set(this.territorios().map((t) => t.nombre_estado))).sort(),
  );

  readonly municipios = computed(() => {
    const est = this.estado();
    return Array.from(
      new Set(
        this.territorios()
          .filter((t) => !est || t.nombre_estado === est)
          .map((t) => t.nombre_municipio),
      ),
    ).sort();
  });

  readonly columns: TableColumn<Con02RutaZona>[] = [
    { key: 'id_ruta', label: 'ID', type: 'number', align: 'right' },
    { key: 'nombre_ruta', label: 'Ruta' },
    { key: 'tipo', label: 'Tipo', type: 'badge' },
    { key: 'nombre_estado', label: 'Estado' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'nivel_dificultad', label: 'Dificultad', type: 'badge' },
    { key: 'duracion_estimada', label: 'Duración (min)', type: 'number', align: 'right' },
    { key: 'estado_ruta', label: 'Estado ruta', type: 'badge' },
    { key: 'categorias', label: 'Categorías' },
  ];

  ngOnInit(): void {
    this.cargarFiltrosYBuscar();
  }

  private async cargarFiltrosYBuscar(): Promise<void> {
    try {
      const [ter, cat] = await Promise.all([
        this.territorioService.listar(),
        this.categoriaService.listar(),
      ]);
      this.territorios.set(ter);
      this.categorias.set(cat);
      await this.buscar();
    } catch (err) {
      this.notify.error(err);
    }
  }

  onEstadoChange(est: string): void {
    this.estado.set(est);
    this.municipio.set('');
  }

  async buscar(): Promise<void> {
    this.loading.set(true);
    try {
      const data = await this.consultaService.con02RutasPorZona(
        this.estado() || null,
        this.municipio() || null,
        this.categoria() || null,
      );
      this.resultados.set(data);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }
}
