import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import { ParadaService, ParadaVista } from '../../core/services/parada.service';
import { Territorio, TerritorioService } from '../../core/services/territorio.service';
import { Via, ViaService } from '../../core/services/via.service';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';
import { ParadaDialogComponent } from './parada-dialog.component';

@Component({
  selector: 'app-paradas-page',
  imports: [MatButtonModule, MatIconModule, DataTableComponent],
  templateUrl: './paradas-page.component.html',
  styleUrl: './paradas-page.component.scss',
})
export class ParadasPageComponent implements OnInit {
  private readonly paradaService = inject(ParadaService);
  private readonly territorioService = inject(TerritorioService);
  private readonly viaService = inject(ViaService);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly paradas = signal<ParadaVista[]>([]);
  readonly territorios = signal<Territorio[]>([]);
  readonly vias = signal<Via[]>([]);
  readonly hitos = signal<HitoVista[]>([]);

  readonly columns: TableColumn<ParadaVista>[] = [
    { key: 'codigo_terminal', label: 'Código' },
    { key: 'nombre', label: 'Parada' },
    { key: 'modalidad_transporte', label: 'Modalidad' },
    { key: 'estado_disponibilidad', label: 'Estado', type: 'badge' },
    { key: 'nivel_adecuacion', label: 'Adecuación' },
    { key: 'tarifa_basica', label: 'Tarifa', type: 'number', align: 'right' },
    { key: 'hora_apertura', label: 'Apertura', format: (r) => r.hora_apertura.slice(0, 5) },
    { key: 'hora_cierre', label: 'Cierre', format: (r) => r.hora_cierre.slice(0, 5) },
    { key: 'nombre_estado', label: 'Estado (geo)' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'vias', label: 'Vías' },
    { key: 'hitos_cercanos', label: 'Hitos cercanos' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const [paradas, territorios, vias, hitos] = await Promise.all([
        this.paradaService.listar(),
        this.territorioService.listar(),
        this.viaService.listar(),
        this.hitoService.listar(),
      ]);
      this.paradas.set(paradas);
      this.territorios.set(territorios);
      this.vias.set(vias);
      this.hitos.set(hitos);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  abrirCrear(): void {
    const ref = this.dialog.open(ParadaDialogComponent, {
      width: '760px',
      maxWidth: '95vw',
      data: {
        mode: 'create',
        territorios: this.territorios(),
        vias: this.vias(),
        hitos: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  abrirEditar(row: ParadaVista): void {
    const ref = this.dialog.open(ParadaDialogComponent, {
      width: '760px',
      maxWidth: '95vw',
      data: {
        mode: 'edit',
        parada: row,
        territorios: this.territorios(),
        vias: this.vias(),
        hitos: this.hitos(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  confirmarEliminar(row: ParadaVista): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '440px',
      data: {
        title: 'Eliminar parada de transporte',
        message: `¿Deseas eliminar la parada "${row.nombre}" (${row.codigo_terminal})?`,
        confirmText: 'Eliminar',
        cancelText: 'Cancelar',
        confirmColor: 'warn',
      },
    });

    ref.afterClosed().subscribe(async (ok) => {
      if (!ok) return;
      this.loading.set(true);
      try {
        await this.paradaService.eliminar(row.codigo_terminal);
        this.notify.success('Parada eliminada correctamente.');
        await this.cargar();
      } catch (err) {
        this.notify.error(err);
        this.loading.set(false);
      }
    });
  }
}
