import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { EventoService, EventoVista } from '../../core/services/evento.service';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';
import { EventoDialogComponent } from './evento-dialog.component';

@Component({
  selector: 'app-eventos-page',
  imports: [MatButtonModule, MatIconModule, DataTableComponent],
  templateUrl: './eventos-page.component.html',
  styleUrl: './eventos-page.component.scss',
})
export class EventosPageComponent implements OnInit {
  private readonly eventoService = inject(EventoService);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly eventos = signal<EventoVista[]>([]);
  readonly hitos = signal<HitoVista[]>([]);

  readonly columns: TableColumn<EventoVista>[] = [
    { key: 'id_evento', label: 'ID', type: 'number', align: 'right' },
    { key: 'nombre', label: 'Evento' },
    { key: 'nombre_hito', label: 'Hito turístico' },
    { key: 'fecha_inicio', label: 'Inicio', type: 'date' },
    { key: 'fecha_fin', label: 'Fin', type: 'date' },
    {
      key: 'en_curso',
      label: 'Estado actual',
      type: 'boolean',
      trueLabel: 'En curso',
      falseLabel: 'Fuera de fecha',
    },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const [eventos, hitos] = await Promise.all([
        this.eventoService.listar(),
        this.hitoService.listar(),
      ]);
      this.eventos.set(eventos);
      this.hitos.set(hitos);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  abrirCrear(): void {
    const ref = this.dialog.open(EventoDialogComponent, {
      width: '500px',
      maxWidth: '95vw',
      data: {
        mode: 'create',
        hitos: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  abrirEditar(row: EventoVista): void {
    const ref = this.dialog.open(EventoDialogComponent, {
      width: '500px',
      maxWidth: '95vw',
      data: {
        mode: 'edit',
        evento: row,
        hitos: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  confirmarEliminar(row: EventoVista): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '440px',
      data: {
        title: 'Eliminar evento temporal',
        message: `¿Deseas eliminar el evento "${row.nombre}" del hito "${row.nombre_hito}"?`,
        confirmText: 'Eliminar',
        cancelText: 'Cancelar',
        confirmColor: 'warn',
      },
    });

    ref.afterClosed().subscribe(async (ok) => {
      if (!ok) return;
      this.loading.set(true);
      try {
        await this.eventoService.eliminar(row.id_evento);
        this.notify.success('Evento eliminado correctamente.');
        await this.cargar();
      } catch (err) {
        this.notify.error(err);
        this.loading.set(false);
      }
    });
  }
}
