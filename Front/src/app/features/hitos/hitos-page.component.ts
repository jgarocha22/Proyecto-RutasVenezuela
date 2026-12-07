import { Component, OnInit, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatIconModule } from '@angular/material/icon';
import { Categoria, CategoriaService } from '../../core/services/categoria.service';
import { HitoService, HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import { Territorio, TerritorioService } from '../../core/services/territorio.service';
import { Via, ViaService } from '../../core/services/via.service';
import { ConfirmDialogComponent } from '../../shared/components/confirm-dialog/confirm-dialog.component';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';
import { HitoDialogComponent } from './hito-dialog.component';

@Component({
  selector: 'app-hitos-page',
  imports: [MatButtonModule, MatIconModule, DataTableComponent],
  templateUrl: './hitos-page.component.html',
  styleUrl: './hitos-page.component.scss',
})
export class HitosPageComponent implements OnInit {
  private readonly hitoService = inject(HitoService);
  private readonly territorioService = inject(TerritorioService);
  private readonly categoriaService = inject(CategoriaService);
  private readonly viaService = inject(ViaService);
  private readonly notify = inject(NotificationService);
  private readonly dialog = inject(MatDialog);

  readonly loading = signal(false);
  readonly hitos = signal<HitoVista[]>([]);
  readonly territorios = signal<Territorio[]>([]);
  readonly categorias = signal<Categoria[]>([]);
  readonly vias = signal<Via[]>([]);

  readonly columns: TableColumn<HitoVista>[] = [
    { key: 'id_hito', label: 'ID', type: 'number', align: 'right' },
    { key: 'nombre_hito', label: 'Hito turístico' },
    { key: 'nombre_estado', label: 'Estado' },
    { key: 'nombre_municipio', label: 'Municipio' },
    { key: 'nombre_parroquia', label: 'Parroquia' },
    { key: 'via', label: 'Vía' },
    { key: 'categorias', label: 'Categorías' },
    { key: 'estado_operativo', label: 'Estado operativo', type: 'badge' },
    { key: 'estado_conservacion', label: 'Conservación', type: 'badge' },
    {
      key: 'libre_acceso',
      label: 'Libre acceso',
      type: 'boolean',
      trueLabel: 'Sí',
      falseLabel: 'No',
    },
    { key: 'elevacion', label: 'Elevación (m)', type: 'number', align: 'right' },
  ];

  ngOnInit(): void {
    this.cargar();
  }

  async cargar(): Promise<void> {
    this.loading.set(true);
    try {
      const [hitos, territorios, categorias, vias] = await Promise.all([
        this.hitoService.listar(),
        this.territorioService.listar(),
        this.categoriaService.listar(),
        this.viaService.listar(),
      ]);
      this.hitos.set(hitos);
      this.territorios.set(territorios);
      this.categorias.set(categorias);
      this.vias.set(vias);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }

  abrirCrear(): void {
    const ref = this.dialog.open(HitoDialogComponent, {
      width: '740px',
      maxWidth: '95vw',
      data: {
        mode: 'create',
        territorios: this.territorios(),
        categorias: this.categorias(),
        vias: this.vias(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  abrirEditar(row: HitoVista): void {
    const ref = this.dialog.open(HitoDialogComponent, {
      width: '740px',
      maxWidth: '95vw',
      data: {
        mode: 'edit',
        hito: row,
        territorios: this.territorios(),
        categorias: this.categorias(),
        vias: this.vias(),
      },
    });
    ref.afterClosed().subscribe((saved) => {
      if (saved) this.cargar();
    });
  }

  confirmarEliminar(row: HitoVista): void {
    const ref = this.dialog.open(ConfirmDialogComponent, {
      width: '440px',
      data: {
        title: 'Eliminar hito turístico',
        message: `¿Deseas eliminar el hito "${row.nombre_hito}" (${row.nombre_municipio}, ${row.nombre_estado})?`,
        confirmText: 'Eliminar',
        cancelText: 'Cancelar',
        confirmColor: 'warn',
      },
    });

    ref.afterClosed().subscribe(async (ok) => {
      if (!ok) return;
      this.loading.set(true);
      try {
        await this.hitoService.eliminar(row.id_hito);
        this.notify.success('Hito eliminado correctamente.');
        await this.cargar();
      } catch (err) {
        this.notify.error(err);
        this.loading.set(false);
      }
    });
  }
}
