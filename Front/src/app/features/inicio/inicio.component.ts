import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { RouterLink } from '@angular/router';
import { NotificationService } from '../../core/services/notification.service';
import { SupabaseService } from '../../core/services/supabase';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

interface HitoResumen {
  id_hito: number;
  nombre_hito: string;
  nombre_estado: string;
  nombre_municipio: string;
  nombre_parroquia: string;
  estado_operativo: string;
  estado_conservacion: string;
  libre_acceso: boolean;
  via: string;
  categorias: string | null;
}

interface QuickModule {
  title: string;
  description: string;
  route: string;
  icon: string;
  stage: string;
}

@Component({
  selector: 'app-inicio',
  imports: [MatButtonModule, MatIconModule, RouterLink, DataTableComponent],
  templateUrl: './inicio.component.html',
  styleUrl: './inicio.component.scss',
})
export class InicioComponent implements OnInit {
  private readonly sb = inject(SupabaseService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly connectionOk = signal<boolean | null>(null);
  readonly hitos = signal<HitoResumen[]>([]);

  readonly columns: TableColumn<HitoResumen>[] = [
    { key: 'id_hito', label: 'ID', type: 'number', align: 'right' },
    { key: 'nombre_hito', label: 'Hito turístico' },
    { key: 'nombre_estado', label: 'Estado' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'estado_operativo', label: 'Estado operativo', type: 'badge' },
    { key: 'estado_conservacion', label: 'Conservación', type: 'badge' },
    {
      key: 'libre_acceso',
      label: 'Libre acceso',
      type: 'boolean',
      trueLabel: 'Sí',
      falseLabel: 'No',
    },
    { key: 'categorias', label: 'Categorías' },
  ];

  readonly quickModules: QuickModule[] = [
    {
      title: 'Territorio y Categorías',
      description: 'Estados, municipios, parroquias y clasificación de hitos.',
      route: '/territorio',
      icon: 'map',
      stage: 'Etapa 2',
    },
    {
      title: 'Hitos turísticos',
      description: 'Gestión de hitos con categorías, horarios y vías.',
      route: '/hitos',
      icon: 'place',
      stage: 'Etapa 3',
    },
    {
      title: 'Eventos y Anclajes 3D',
      description: 'Eventos temporales y puntos de realidad aumentada.',
      route: '/eventos',
      icon: 'view_in_ar',
      stage: 'Etapa 4',
    },
    {
      title: 'Paradas de transporte',
      description: 'Terminales, modalidades, equipamiento y conexiones.',
      route: '/paradas',
      icon: 'directions_bus',
      stage: 'Etapa 5',
    },
    {
      title: 'Consultas CON / FVA',
      description: 'Fichas, buscador de rutas, evaluaciones, AR y credenciales.',
      route: '/consultas/ficha-hito',
      icon: 'search',
      stage: 'Etapa 6',
    },
    {
      title: 'Reportes PDF / Impresión',
      description: 'REP-01, REP-04 y REP-06 exportables a PDF.',
      route: '/reportes/afluencia-hito',
      icon: 'bar_chart',
      stage: 'Etapa 7',
    },
  ];

  ngOnInit(): void {
    this.cargarPreviewHitos();
  }

  async cargarPreviewHitos(): Promise<void> {
    this.loading.set(true);
    try {
      const data = await this.sb.select<HitoResumen>('v_hitos');
      this.hitos.set(data);
      this.connectionOk.set(true);
    } catch (err) {
      this.connectionOk.set(false);
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  onPreviewView(row: HitoResumen): void {
    this.notify.info(`Vista previa: ${row.nombre_hito} (${row.nombre_estado})`);
  }

  onPreviewEdit(row: HitoResumen): void {
    this.notify.info(`Acción Editar probada sobre "${row.nombre_hito}" (Etapa 3).`);
  }

  onPreviewDelete(row: HitoResumen): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '420px',
      data: {
        title: 'Prueba de confirmación',
        message: `Has pulsado Eliminar en "${row.nombre_hito}". En la Etapa 3 esto ejecutará fn_eliminar_hito.`,
        confirmText: 'Entendido',
        cancelText: 'Cerrar',
        confirmColor: 'primary',
      },
    });
    ref.afterClosed().subscribe((ok) => {
      if (ok) {
        this.notify.success('Diálogo de confirmación funcionando correctamente.');
      }
    });
  }
}
