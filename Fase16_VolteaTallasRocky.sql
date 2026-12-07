SET NOCOUNT ON;
SET XACT_ABORT ON;
-- Voltea las tallas ROCKY guardadas con la letra del largo primero (L x 30/9 -> 30/9 x L)
BEGIN TRAN;
UPDATE tallas SET size_izquierdo = size_derecho, size_derecho = size_izquierdo
 WHERE tipo = 'ROCKY' AND estilo IN ('MJ81454099','MJ84654073')
   AND size_izquierdo NOT LIKE '%[0-9]%' AND size_derecho LIKE '%[0-9]%';
PRINT 'tallas: ' + CAST(@@ROWCOUNT AS varchar);
UPDATE catProductos SET size_izquierdo = size_derecho, size_derecho = size_izquierdo
 WHERE prod_cd IN ('MJ81454099','MJ84654073')
   AND size_izquierdo NOT LIKE '%[0-9]%' AND size_derecho LIKE '%[0-9]%';
PRINT 'catProductos: ' + CAST(@@ROWCOUNT AS varchar);
UPDATE Inventario SET size_izquierdo = size_derecho, size_derecho = size_izquierdo
 WHERE prod_cd IN ('MJ81454099','MJ84654073')
   AND size_izquierdo NOT LIKE '%[0-9]%' AND size_derecho LIKE '%[0-9]%';
PRINT 'Inventario: ' + CAST(@@ROWCOUNT AS varchar);
COMMIT;
SELECT estilo, MIN(size_izquierdo + ' x ' + size_derecho) ejemplo FROM tallas WHERE estilo IN ('MJ81454099','MJ84654073') GROUP BY estilo;
SELECT prod_cd, MIN(size_izquierdo + ' x ' + size_derecho) ejemplo, COUNT(*) cajas FROM Inventario WHERE prod_cd IN ('MJ81454099','MJ84654073') GROUP BY prod_cd;
