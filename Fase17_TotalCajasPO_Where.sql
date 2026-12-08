-- Fase 17 (2026-12-08): los update de totalCajasPO no tenian WHERE y reescribian todo catProductos en cada escaneo.
-- Ya aplicado en Inventario (prod).
USE Inventario
GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2018-10-05
-- Description:	Consulta CANTIDAD,UPC,CAJA,TIPOCAJA
-- EXEC ConsultaProductosNuevo 7931287,'33','AFDJ3620','29','30'
--		/*99 ES PREPACK*/
        /*1000 ES LEVIS CINTAS IMPORTADO Y TODO LO QUE SE DE DE ALTA MANUAL */
        /*88  ES TARGET */ 

-- =============================================
ALTER PROCEDURE [dbo].[ConsultaProductosNuevo]
@po		VARCHAR(MAX),
@poItem VARCHAR(150),
@prodCd	VARCHAR(150),
@sizeIzquierdo	VARCHAR(150),
@sizederecho	VARCHAR(150)
AS
BEGIN
	SET NOCOUNT ON;
--Declare @po		NUMERIC
--Declare @poItem VARCHAR(150)
--Declare @prodCd	VARCHAR(150)
----Declare @size	VARCHAR(150)
--Declare @sizederecho	VARCHAR(150)
--Declare @sizeIzquierdo	VARCHAR(150)

--SET @po= 7931287 		--4100408317		
--SET @poItem='33'
--SET @prodCd='WMRB3620'		--'18181-0025'	
----SET @size='25 x R'
--SET @sizeIzquierdo	='25'
--SET @sizederecho	='R'

 update c
 set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po )
 from [Inventario].[dbo].[catProductos] as c
  where c.po_numero=@po

set @sizeIzquierdo =LTRIM(@sizeIzquierdo) ;
set @sizederecho =LTRIM(@sizederecho) ;


set @sizeIzquierdo =RTRIM(@sizeIzquierdo) ;
set @sizederecho =RTRIM(@sizederecho) ;

	Declare @Productos Table
	( id	int,
	NumeroCarton	nvarchar(150),
	NumeroProducto	nvarchar(150),
	Tamaño			nvarchar(150),
	UPC				nvarchar(150),
	Cantidad		nvarchar(150),
	TipoCarton		nvarchar(150),	
	ProductCode		nvarchar(150),
	vendor			nvarchar(150) NULL
	)
	

	IF (SELECT 
			COUNT(id) 
			FROM [dbo].catProductos cp
		WHERE 
			po_item= @poItem --'10'  
			and po_numero= @po --'4100399197' 
			and prod_cd= @prodCd --'00501-2673'
			and cp.size_izquierdo= (SELECT  LEFT(@sizeIzquierdo, 5)) 
			and cp.size_derecho= (SELECT RIGHT(@sizederecho, 2))
			and (po_item <> '66' and  po_item <> '44' )
			)>0
	BEGIN

	Insert into @Productos 
	
	SELECT TOP 1
			id as id,
			CASE WHEN po_item <> '33' then CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd
			 and i.id_status!=4),'')))
			 else 
			 (SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.id_status!=4)  
			 end as NumeroCarton,
			prod_cd as NumeroProducto,
			 case when @prodCd='88' then cp.size_izquierdo else cp.size_izquierdo +' x '+cp.size_derecho end as Tamaño,
			upc as UPC,
			cantidad as Cantidad,
			ctn_type_cd as TipoCarton,
			prod_cd as ProductCode,
			vendor as Vendor
			FROM [dbo].catProductos cp
		WHERE 
			po_item= @poItem --'10'  
			and po_numero= @po --'4100399197' 
			and prod_cd= @prodCd --'00501-2673'
			and cp.size_izquierdo= (SELECT  LEFT(@sizeIzquierdo, 5)) --@size (SELECT LEFT('40 x 32', 2))
			and cp.size_derecho= (SELECT RIGHT(@sizederecho, 2))-- (SELECT RIGHT('40 x 32', 2))
			ORDER BY 
		 create_dtm DESC
	END
	ELSE
	BEGIN


		Insert into @Productos 
		SELECT TOP 1
				id as id,
				0 as NumeroCarton,
				prod_cd as NumeroProducto,
				 case when cp.size_derecho IS NOT NULL then cp.size_izquierdo +' x '+cp.size_derecho else cp.size_izquierdo  end as Tamaño,
				upc as UPC,
				cantidad as Cantidad,
				ctn_type_cd as TipoCarton,
				prod_cd as ProductCode,
				vendor as Vendor
				FROM [dbo].catProductos cp
			WHERE 
				po_item= @poItem
				and po_numero= @po 
				and prod_cd= @prodCd 
				and cp.size_izquierdo= @sizeIzquierdo 
				and cp.size_derecho= @sizederecho
				ORDER BY 
		 create_dtm DESC

	END
		
		



		
	 IF @poItem = 1000 /*CINTAS Y LEVIS IMPORTADO*/
	 BEGIN 

	 SELECT id,
			NumeroCarton as CartonNumber,
			NumeroProducto as ProductCode,
			Tamaño Size,
			UPC,
			vendor,
			ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
			TipoCarton CartonType,
			p.cantidad,
			ProductCode as ProductCode
		FROM @Productos as p
		INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad



	 END
	 ELSE   IF @poItem = 99 /*PREPACK*/
	 BEGIN

	 SELECT 
			id as id,CONVERT(VARCHAR(MAX),(isnull((
			SELECT count(i.id) 
			FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem 
			and i.po_numero= @po 
			and i.prod_cd=@prodCd
			 and i.id_status!=4
			)
			
			
			,''))) as CartonNumber
			,prod_cd as ProductCode
			, case when @prodCd='88' then cp.size_izquierdo else cp.size_izquierdo +' x '+cp.size_derecho end as size
			,upc as UPC,vendor,
			isnull(convert(bigint,(select sum(cantidad) FROM [Inventario].[dbo].[PrepackDetalle] where idPrepack=@prodCd  )),(select top 1 c.totalCajasPO FROM catProductos c  where c.po_item= @poItem and c.po_numero= @po and c.prod_cd= @prodCd))  as TotalUnits,
			ctn_type_cd as CartonType,
			convert(nvarchar,cantidad) as cantidad
			FROM [dbo].catProductos cp
		WHERE 
			po_item= @poItem --'10'  
			and po_numero= @po --'4100399197' 
			and prod_cd= @prodCd --'00501-2673'


		--ORDER BY 
		-- create_dtm DESC		
		--SELECT convert(int,(ROW_NUMBER() OVER(ORDER BY id ASC))) AS id
		--	  ,convert(varchar,cn_tag_num) as CartonNumber
		--	  ,convert(varchar,(id)) as ProductCode
		--	  ,size
		--	  ,upc
		--	  ,convert(bigint,(select sum(cantidad) FROM [Inventario].[dbo].[PrepackDetalle] where idPrepack=@prodCd  ))  as TotalUnits
		--	  ,'NA' CartonType
		--	  ,convert(nvarchar,cantidad) as cantidad
		--	  ,'NA' as ProductCode
		--  FROM [Inventario].[dbo].[PrepackDetalle]
		--  where idPrepack=@prodCd
	END
	ELSE  IF @poItem = 88   /*TARGET*/ 
	 BEGIN
	 DELETE FROM  @Productos 
	 Insert into @Productos 	
		SELECT TOP 1
			id as id,
			CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd 
			 and i.id_status!=4),''))) as NumeroCarton,
			prod_cd as NumeroProducto,
			cp.size_izquierdo as Tamaño,
			upc as UPC,
			cantidad as Cantidad,
			ctn_type_cd as TipoCarton,
			prod_cd as ProductCode,
			vendor as Vendor
			FROM [dbo].catProductos cp
		WHERE 
			po_item= @poItem --'10'  
			and po_numero= @po --'4100399197' 
			and prod_cd= @prodCd --'00501-2673'
			and cp.size_izquierdo=@sizeIzquierdo --@size (SELECT LEFT('40 x 32', 2))
		ORDER BY 
		 create_dtm DESC

		SELECT id,
			CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd 
			 and i.id_status!=4),''))) as CartonNumber,
			NumeroProducto as ProductCode,
			Tamaño Size,
			UPC,
			vendor,
			ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
			TipoCarton CartonType,
			p.cantidad,
			ProductCode as ProductCode
		FROM @Productos as p
		INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad
	 END
	ELSE
	BEGIN
		SELECT 
			id,
			CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd 
			 and i.id_status!=4),''))) as CartonNumber,
			NumeroProducto as ProductCode,
			Tamaño Size,
			UPC,
			vendor,
			ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
			TipoCarton CartonType,
			p.cantidad,
			ProductCode as ProductCode
		FROM @Productos as p
		INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad

		
	END
	
END


GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2018-10-05
-- Description:	Consulta CANTIDAD,UPC,CAJA,TIPOCAJA
-- EXEC ConsultaProductosZumies '130259','66','MAJ9878009','L'


--- Cambio de  po_item=@poItem en varias partes
--		/*99 ES PREPACK*/
        /*1000 ES LEVIS CINTAS IMPORTADO Y TODO LO QUE SE DE DE ALTA MANUAL */
        /*88  ES TARGET */ 
-- =============================================
ALTER PROCEDURE [dbo].[ConsultaProductosZumies]
@po		VARCHAR(MAX),
@poItem VARCHAR(MAX),
@prodCd	VARCHAR(MAX),--ESTILO
@size	VARCHAR(MAX)
AS
BEGIN
SET NOCOUNT ON;

--Declare @po		NUMERIC
--Declare @poItem VARCHAR(150)
--Declare @prodCd	VARCHAR(150)
--Declare @size	VARCHAR(150)
--SET @po= 789456 		--4100408317		
--SET @poItem='66'
--SET @prodCd='MB90530001'		--'18181-0025'	
--SET @size='30 x 25'
--Declare @CantidaCajas Table
--	( cantidadCajas	int)
--	Insert into @CantidaCajas
--	select distinct [cantidadCajas] FROM [dbo].catProductos c where c.po_item= @poItem and c.po_numero= @po and c.prod_cd= @prodCd 

DECLARE @cajasEscaneadasporTalla NUMERIC(18,0)
DECLARE @cantidadCajasRequeridasporTalla NUMERIC(18,0)

 update c
 set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po  and po_item=@poItem )
 from [Inventario].[dbo].[catProductos] as c
  where c.po_numero=@po


 IF  @poItem='77' 
 begin
		SET @cajasEscaneadasporTalla=(SELECT count(*) FROM  [Inventario].[dbo].[Inventario]
										WHERE po_numero=@po  and po_item=@poItem and size_izquierdo=@size AND id_status<>4)
			
			
		SET @cantidadCajasRequeridasporTalla=(SELECT cp.cantidadCajas
												FROM [dbo].catProductos cp
												WHERE cp.po_numero= @po and cp.po_item=@poItem and  cp.size_izquierdo=@size)
end
else  IF  @poItem='66' 
begin 

		SET @cajasEscaneadasporTalla=
		(SELECT count(*) FROM  [Inventario].[dbo].[Inventario]
			WHERE po_numero=@po  
			and po_item=@poItem 
			and CASE WHEN size_derecho IS NULL   OR size_derecho='' 
			THEN size_izquierdo ELSE (size_izquierdo +' x '+size_derecho) END=@size 
			AND id_status<>4)
			
			
		SET @cantidadCajasRequeridasporTalla=
		(SELECT cp.cantidadCajas
		 FROM [dbo].catProductos cp
		 WHERE cp.po_numero= @po 
		 and cp.po_item=@poItem 
		 and CASE WHEN size_derecho IS NULL   OR size_derecho='' 
		 THEN size_izquierdo ELSE (size_izquierdo +' x '+size_derecho) END=@size 
			)
end




Declare @Productos Table
(id						int,
NumeroCaja				nvarchar(150),
estilo					nvarchar(150),
[po_numero]				nvarchar(150),
itemDescription			nvarchar(150),
[color]					nvarchar(150),
[cantidadCajas]			NUMERIC(18,0),
totalCajasPO			NUMERIC(18,0),
[Talla]					nvarchar(150),	
[cantidad]				nvarchar(150),
[upc]					nvarchar(150) NULL,
[escaneado]				bit)


			IF @cajasEscaneadasporTalla<@cantidadCajasRequeridasporTalla 
			and @poItem='77' OR @poItem='88' OR @poItem='99'
			begin
			
						update c
						set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po  and po_item=@poItem)
						from [Inventario].[dbo].[catProductos] as c
						 where c.po_numero=@po
						Insert into @Productos 	
						SELECT TOP 1
							cp.id as id
							,isnull((SELECT count(i.id) 
							FROM  [Inventario].[dbo].[Inventario] i 
							where i.po_item= @poItem and i.po_numero= @po and i.id_status!=4),0) as CartonNumber
							,cp.[prod_cd]
							,cp.[po_numero]
							,cp.[itemDescription]
							,ISNULL(cp.[color],0) COLOR
							,isnull(cp.cantidadCajas,0) as cantidadCajas
							,isnull(totalCajasPO,0)
							,cp.[size_izquierdo]
							,cp.[cantidad]
							,cp.[upc]
							,ISNULL([escaneado],0) escaneado
							FROM [dbo].catProductos cp
						WHERE 
							cp.po_item= @poItem  
							and cp.po_numero= @po
							and cp.size_izquierdo=@size			
						ORDER BY 
						 cantidad DESC

					 SELECT id as id
							,NumeroCaja+0 as NumeroCaja
							,[estilo]
							,[po_numero]
							,[itemDescription]
							,ROW_NUMBER() OVER (PARTITION BY cantidad ORDER BY cantidad DESC) as TotalUnits
							,ISNULL([color],'') as color
					  /*nuevo inicio */
							,[cantidadCajas]
							,totalCajasPO	
							,@cajasEscaneadasporTalla	cajasEscaneadasporTalla
					  /*nuevo fin */
							,[Talla]
							,[cantidad]
							,[upc]
							,ISNULL([escaneado],0) as escaneado
							FROM @Productos as p
							INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad


			end



			
			IF @cajasEscaneadasporTalla<@cantidadCajasRequeridasporTalla and  @poItem='66' 
			begin
			
						update c
						set c.totalCajasPO = ( select sum([cantidadCajas]) 
						from [Inventario].[dbo].[catProductos] where po_numero=@po  and po_item=@poItem)
						from [Inventario].[dbo].[catProductos] as c
						 where po_numero=@po 

						 update c
				 set c.escaneado=
				 ( select count(i.id) 
				 from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po AND i.id_status<>4 
				  and CASE WHEN size_derecho IS NULL   OR size_derecho='' 
		 THEN size_izquierdo ELSE (size_izquierdo +' x '+size_derecho) END=@size  
				 )
				 from [Inventario].[dbo].[catProductos] as c
				  where  po_numero=@po  and CASE WHEN size_derecho IS NULL   OR size_derecho='' 
		 THEN size_izquierdo ELSE (size_izquierdo +' x '+size_derecho) END=@size 


						Insert into @Productos 	
						SELECT TOP 1
							cp.id as id
							,isnull((SELECT count(i.id) 
							FROM  [Inventario].[dbo].[Inventario] i 
							where i.po_item= @poItem and i.po_numero= @po and i.id_status!=4),0) as CartonNumber
							,cp.[prod_cd]
							,cp.[po_numero]
							,cp.[itemDescription]
							,ISNULL(cp.[color],0) COLOR
							,isnull(cp.cantidadCajas,0) as cantidadCajas
							,isnull(totalCajasPO,0)
							,  CASE WHEN size_derecho IS NULL   OR size_derecho='' 
		 THEN size_izquierdo ELSE (size_izquierdo +' x '+size_derecho) end  as size_izquierdo
							,cp.[cantidad]
							,cp.[upc]
							,ISNULL([escaneado],0) escaneado
							FROM [dbo].catProductos cp
						WHERE 
							cp.po_item= @poItem  
							and cp.po_numero= @po
							 and CASE WHEN size_derecho IS NULL   OR size_derecho='' 
		 THEN size_izquierdo ELSE (size_izquierdo +' x '+size_derecho) END=@size 
						ORDER BY 
						 cantidad DESC

					 SELECT id as id
							,NumeroCaja+0 as NumeroCaja
							,[estilo]
							,[po_numero]
							,[itemDescription]
							,ROW_NUMBER() OVER (PARTITION BY cantidad ORDER BY cantidad DESC) as TotalUnits
							,ISNULL([color],'') as color
							,[cantidadCajas]
							,totalCajasPO	
							,@cajasEscaneadasporTalla	cajasEscaneadasporTalla
							,[Talla]
							,[cantidad]
							,[upc]
							,ISNULL([escaneado],0) as escaneado
							FROM @Productos as p
							INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad


			end


			if @poItem!='66' AND  @poItem!='77' AND @poItem!='88' AND @poItem!='99'
			begin
			
update c
 set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po  and po_item=@poItem)
 from [Inventario].[dbo].[catProductos] as c
  where c.po_numero=@po
					Insert into @Productos 	
						SELECT TOP 1
							cp.id as id
							,isnull((SELECT count(i.id) 
							FROM  [Inventario].[dbo].[Inventario] i 
							where i.po_item= @poItem and i.po_numero= @po  and i.id_status!=4),0) as CartonNumber
							,cp.[prod_cd]
							,cp.[po_numero]
							,cp.[itemDescription]
							,cp.[color]
					  /*nuevo inicio */
							,isnull(cp.cantidadCajas,0) as cantidadCajas
							,isnull(totalCajasPO,0)
					  /*nuevo fin */
							,cp.[size_izquierdo]
							,cp.[cantidad]
							,cp.[upc]
							,[escaneado]
							FROM [dbo].catProductos cp
						WHERE 
							cp.po_item= @poItem  
							and cp.po_numero= @po
							and cp.size_izquierdo=@size			
						ORDER BY 
						 cantidad DESC
					 SELECT id as id
							,NumeroCaja+0 as NumeroCaja
							,[estilo]
							,[po_numero]
							,[itemDescription]
							,ROW_NUMBER() OVER (PARTITION BY cantidad ORDER BY cantidad DESC) as TotalUnits
							,[color]
					  /*nuevo inicio */
							,[cantidadCajas]
							,totalCajasPO	
							,(SELECT count(*)  
							FROM  [Inventario].[dbo].[Inventario]
							WHERE po_numero=@po  and po_item=@poItem and size_izquierdo=@size
							AND id_status<>4)	cajasEscaneadasporTalla
					  /*nuevo fin */
							,[Talla]
							,[cantidad]
							,[upc]
							,[escaneado]
							FROM @Productos as p
							INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad
			end


END


GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2018-10-05
-- Description:	Consulta CANTIDAD,UPC,CAJA,TIPOCAJA
-- EXEC ConsultaProductos_Varchar 'X2512','22','ASO652','ASO652-2XL',''

-- EXEC ConsultaProductos_Varchar '70276459','1000','','34','36'

--		/*99 ES PREPACK*/
        /*1000 ES LEVIS CINTAS IMPORTADO Y TODO LO QUE SE DE DE ALTA MANUAL */
        /*88  ES TARGET */ 
-- =============================================
ALTER PROCEDURE [dbo].[ConsultaProductos_Varchar]
@po		 VARCHAR(150),
@poItem VARCHAR(150),
@prodCd	VARCHAR(150) =NULL,
@sizeIzquierdo	VARCHAR(150),
@sizederecho	VARCHAR(150)=NULL
AS
BEGIN
	SET NOCOUNT ON;
--Declare @po		 VARCHAR(150)
--Declare @poItem VARCHAR(150)
--Declare @prodCd	VARCHAR(150)
--Declare @sizederecho	VARCHAR(150)
--Declare @sizeIzquierdo	VARCHAR(150)
--SET @po= '70276459' 		--4100408317		
--SET @poItem='1000'
--SET @prodCd=''		--'18181-0025'	
--SET @sizeIzquierdo	='34'
--SET @sizederecho	='36'

set @sizeIzquierdo =LTRIM(@sizeIzquierdo) ;
set @sizederecho =LTRIM(@sizederecho);
set @sizeIzquierdo =RTRIM(@sizeIzquierdo);
set @sizederecho =RTRIM(@sizederecho);
	
				Declare @Productos Table
				( id	int,
				NumeroCarton	nvarchar(150),
				NumeroProducto	nvarchar(150),
				Tamaño			nvarchar(150),
				UPC				nvarchar(150),
				Cantidad		nvarchar(150),
				TipoCarton		nvarchar(150),	
				ProductCode		nvarchar(150),
				vendor			nvarchar(150) NULL
				)
	

					IF (
					SELECT 
						COUNT(id) 
						FROM [dbo].catProductos cp
					WHERE 
						po_item= @poItem --'10'  
						and po_varchar= @po --'4100399197' 
						and prod_cd= @prodCd --'00501-2673'
						and cp.size_izquierdo= (@sizeIzquierdo) 
						and cp.size_derecho= (@sizederecho)
						and po_item <> '66'
						)>0
				BEGIN

	
				 update c
				 set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_varchar=@po )
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_varchar=@po

				Insert into @Productos 	
				SELECT TOP 1
						id as id,
						CASE WHEN po_item <> '33' then CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_varchar= @po and i.prod_cd= @prodCd
						 and i.id_status!=4),'')))
						 else 
						 (SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_varchar= @po and i.id_status!=4)  
						 end as NumeroCarton,
						prod_cd as NumeroProducto,
						 case when @prodCd='88' then cp.size_izquierdo else cp.size_izquierdo +' x '+cp.size_derecho end as Tamaño,
						upc as UPC,
						cantidad as Cantidad,
						ctn_type_cd as TipoCarton,
						prod_cd as ProductCode,
						vendor as Vendor
						FROM [dbo].catProductos cp
					WHERE 
						po_item= @poItem --'10'  
						and po_varchar=@po --'4100399197' 
						and prod_cd=@prodCd --'00501-2673'
						and cp.size_izquierdo=@sizeIzquierdo
						and cp.size_derecho=@sizederecho
						ORDER BY 
					 create_dtm DESC




				END
				ELSE
				begin
	
				IF (SELECT 
						COUNT(id) 
						FROM [dbo].catProductos cp
					WHERE 
						po_item= @poItem --'10'  
						and po_numero= @po --'4100399197' 
						and prod_cd= @prodCd --'00501-2673'
						and cp.size_izquierdo= (SELECT  LEFT(@sizeIzquierdo, 5)) 
						and cp.size_derecho= (SELECT RIGHT(@sizederecho, 2))
						and (po_item <> '66' and  po_item <> '44' )
						)>0
				BEGIN
	

				 update c
				 set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po )
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_numero=@po

				Insert into @Productos 	
				SELECT TOP 1
						id as id,
						CASE WHEN po_item <> '33' then CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd
						 and i.id_status!=4),'')))
						 else 
						 (SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.id_status!=4)  
						 end as NumeroCarton,
						prod_cd as NumeroProducto,
						 case when @prodCd='88' then cp.size_izquierdo else cp.size_izquierdo +' x '+cp.size_derecho end as Tamaño,
						upc as UPC,
						cantidad as Cantidad,
						ctn_type_cd as TipoCarton,
						prod_cd as ProductCode,
						vendor as Vendor
						FROM [dbo].catProductos cp
					WHERE 
						po_item= @poItem --'10'  
						and po_numero= @po --'4100399197' 
						and prod_cd= @prodCd --'00501-2673'
						and cp.size_izquierdo= (SELECT  LEFT(@sizeIzquierdo, 5)) --@size (SELECT LEFT('40 x 32', 2))
						and cp.size_derecho= (SELECT RIGHT(@sizederecho, 2))-- (SELECT RIGHT('40 x 32', 2))
						ORDER BY 
					 create_dtm DESC
				END
				ELSE
				BEGIN
					Insert into @Productos 
					SELECT TOP 1
							id as id,
							0 as NumeroCarton,
							prod_cd as NumeroProducto,
							 case when cp.size_derecho IS NOT NULL then cp.size_izquierdo +' x '+cp.size_derecho else cp.size_izquierdo  end as Tamaño,
							upc as UPC,
							cantidad as Cantidad,
							ctn_type_cd as TipoCarton,
							prod_cd as ProductCode,
							vendor as Vendor
							FROM [dbo].catProductos cp
						WHERE 
							po_item= @poItem
							and po_numero= @po 
							and prod_cd= @prodCd 
							and cp.size_izquierdo= @sizeIzquierdo 
							and cp.size_derecho= @sizederecho
							ORDER BY 
					 create_dtm DESC

				END
			end
	
		
		


		--select * FROM @Productos as p

		
				 IF @poItem = 1000 /*CINTAS Y LEVIS IMPORTADO*/
				 BEGIN 

				 SELECT id,
						NumeroCarton as CartonNumber,
						 case when NumeroProducto='' then 'x' else NumeroProducto end  as ProductCode,
						Tamaño Size,
						UPC,
						isnull(vendor,'x') as vendor,
						ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
						TipoCarton CartonType,
						p.cantidad,
						 case when ProductCode='' then 'x' else ProductCode end  as ProductCode
					FROM @Productos as p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad

				 END
				 ELSE   IF @poItem = 99 /*PREPACK*/
				 BEGIN

					 SELECT 
							id as id,CONVERT(VARCHAR(MAX),(isnull((
							SELECT count(i.id) 
							FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem 
							and i.po_numero= @po 
							and i.prod_cd=@prodCd
							 and i.id_status!=4
							)
			
			
							,''))) as CartonNumber
							,prod_cd as ProductCode
							, case when @prodCd='88' then cp.size_izquierdo else cp.size_izquierdo +' x '+cp.size_derecho end as size
							,upc as UPC,vendor,
							isnull(convert(bigint,(select sum(cantidad) FROM [Inventario].[dbo].[PrepackDetalle] where idPrepack=@prodCd  )),(select top 1 c.totalCajasPO FROM catProductos c  where c.po_item= @poItem and c.po_numero= @po and c.prod_cd= @prodCd))  as TotalUnits,
							ctn_type_cd as CartonType,
							convert(nvarchar,cantidad) as cantidad
							FROM [dbo].catProductos cp
						WHERE 
							po_item= @poItem --'10'  
							and po_numero= @po --'4100399197' 
							and prod_cd= @prodCd --'00501-2673'

				END
				ELSE  IF @poItem = 88   /*TARGET*/ 
				 BEGIN
				
				DELETE FROM  @Productos 
				 Insert into @Productos 	
					SELECT TOP 1
						id as id,
						CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd 
						 and i.id_status!=4),''))) as NumeroCarton,
						prod_cd as NumeroProducto,
						cp.size_izquierdo as Tamaño,
						upc as UPC,
						cantidad as Cantidad,
						ctn_type_cd as TipoCarton,
						prod_cd as ProductCode,
						vendor as Vendor
						FROM [dbo].catProductos cp
					WHERE 
						po_item= @poItem --'10'  
						and po_numero= @po --'4100399197' 
						and prod_cd= @prodCd --'00501-2673'
						and cp.size_izquierdo=@sizeIzquierdo --@size (SELECT LEFT('40 x 32', 2))
					ORDER BY 
					 create_dtm DESC

					SELECT id,
						CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd 
						 and i.id_status!=4),''))) as CartonNumber,
						NumeroProducto as ProductCode,
						Tamaño Size,
						UPC,
						vendor,
						ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
						TipoCarton CartonType,
						p.cantidad,
						ProductCode as ProductCode
					FROM @Productos as p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad
				 END
				 ELSE   IF @poItem = 44 /*OLDNAVY*/
				BEGIN
	 
					SELECT 
						1,
						CONVERT(VARCHAR(MAX),(isnull((SELECT sum(CONVERT(int,i.ctn_type_cd)) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_varchar= @po and i.prod_cd= @prodCd 
						 and i.id_status!=4 ),'')))  as CartonNumber,
						'1' as ProductCode,
						''  as Size,
						''  as UPC,
						''  as vendor,
						ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
						'' CartonType,
						p.cantidad,
						ProductCode as ProductCode
					FROM @Productos as p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad

				END
				ELSE if (SELECT 
						count(id)
					FROM @Productos as p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad)>0
				BEGIN	
	
					SELECT 
						id,
						CONVERT(VARCHAR(MAX),(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @poItem and i.po_numero= @po and i.prod_cd= @prodCd 
						 and i.id_status!=4),''))) as CartonNumber,
						NumeroProducto as ProductCode,
						Tamaño Size,
						UPC,
						vendor,
						ROW_NUMBER() OVER (PARTITION BY NumeroCarton ORDER BY NumeroCarton DESC) as TotalUnits,
						TipoCarton CartonType,
						p.cantidad,
						ProductCode as ProductCode
					FROM @Productos as p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad

		END



		IF (SELECT COUNT(estilo)
	FROM [dbo].catProductos cp
	where  po_varchar=@po 
	and marca= 'IFR' AND estilo=@prodCd)>0
		BEGIN
			 update c
				 set c.totalCajasPO = ( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_varchar=@po )
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_varchar=@po
					 
				 SELECT id,
						'0' as CartonNumber,
						p.estilo as ProductCode,
						p.size_izquierdo Size,
						UPC,
						ROW_NUMBER() OVER (PARTITION BY (select 1) ORDER BY (select 1) DESC) as TotalUnits,
						CAST(p.cantidad AS VARCHAR(150)) as cantidad,
						p.marca CartonType,
						p.estilo as ProductCode	
					FROM [dbo].catProductos p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad
					where p.po_varchar=@po	and p.marca= 'IFR' and p.estilo=@prodCd and p.size_izquierdo=@sizeIzquierdo






		END



		
		IF (SELECT COUNT(estilo)
	FROM [dbo].catProductos cp
	where  po_varchar=@po 
	and marca= 'TYNDALE' AND estilo=@prodCd)>0
		BEGIN

					 
				 SELECT id,
						'0' as CartonNumber,
						p.estilo as ProductCode,
						p.size_izquierdo Size,
						UPC,
						ROW_NUMBER() OVER (PARTITION BY (select 1) ORDER BY (select 1) DESC) as TotalUnits,
						CAST(p.cantidad AS VARCHAR(150)) as cantidad,
						p.marca CartonType,
						p.estilo as ProductCode	
					FROM [dbo].catProductos p
					INNER JOIN [Inventario].[dbo].[generator_256] g ON g.n BETWEEN 1 AND p.cantidad
					where p.po_varchar=@po	and p.marca= 'TYNDALE' and p.estilo=@prodCd and p.size_izquierdo=@sizeIzquierdo






		END
END


GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2022-06-16
-- Description:	Guardar en GuardarBens  --55
-- =============================================
ALTER PROCEDURE [dbo].[GuardarBens]
@po					VARCHAR(MAX),
@po_varchar         varchar(350),
@estilo				varchar(150),
@cantidad			decimal(18)  ,
@upc				varchar(150),
@idSize				int,
@itemDescription    varchar(250),
@color			    varchar(150),
@escaneado			int,
@idusuario			int
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE  @RESPUESTA INT
	DECLARE @TallaIzq VARCHAR(50)
	DECLARE @TallaDer VARCHAR(50)
	set @RESPUESTA= 0;

	SET @TallaIzq = (SELECT [size_izquierdo] FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)
	
	SET @TallaDer = (SELECT [size_derecho] FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)


	
	DECLARE @EXISTEN_TALLAS INT
	SET @EXISTEN_TALLAS=(select COUNT(*) 
						 from [Inventario].[dbo].[catProductos] 
						 where po_numero=@po 
						 and size_izquierdo=@TallaIzq 
						 and size_derecho=@TallaDer)

	IF @EXISTEN_TALLAS>0
	BEGIN
		  	 set @RESPUESTA=  1
	END
	ELSE 
	BEGIN
	
	SET NOCOUNT ON;
			INSERT INTO [Inventario].[dbo].[catProductos]
      						  ([prod_cd]
						  ,[po_numero]
						  ,[po_varchar]
						  ,[po_item]
						  ,[itemDescription]
						  ,[color]
						  ,[size_izquierdo]
						  ,[size_derecho]
						  ,[cantidad]
						  /*nuevo inicio */
						  ,[cantidadCajas]
						  /*nuevo fin */
						  ,[upc]
						  ,[escaneado]
						  ,create_iduser
						  ,create_dtm
						  ,update_iduser
						  ,update_dtm
						  ,delete_iduser
						  ,delete_dtm
						  )
						VALUES(@estilo,
							   @po,
							   @po_varchar,
							   55,
							   @itemDescription,
							   @color,
							   (SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize),
							   (SELECT [size_derecho]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize),
							   Convert(numeric(18, 0),@cantidad),
						  /*nuevo inicio */
							   0,
						  /*nuevo fin */
							   @upc,
							   0,
							   @idusuario,
							   GETDATE(),
							   NULL,
							   NULL,
							   NULL,
							   NULL
							   )

							 --SELECT @@IDENTITY

		  
					 update c
					 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po and [po_item]=55)
					 from [Inventario].[dbo].[catProductos] as c
					  where c.po_numero=@po



							 	 set @RESPUESTA= 0

	END


	SELECT @RESPUESTA as RESPUESTA
END

GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2018-10-11
-- Description:	Guardar en Inventario
-- exec GuardarInventario 94652,'X2514','X2514','22','10','2XLT:2,2XL:2,4XLT:2, S:2,XLT:2, ',NULL,'52623313555',NULL,'ASO652','1',58,0,0,0,1
-- =============================================
ALTER PROCEDURE [dbo].[GuardarInventario]
@id_CatProductos	bigINT				=NULL,
@po_numero			varchar(max)	=NULL,
@po_varchar			varchar(150)	=NULL,
@po_item			varchar(50)		,
@cantidad			numeric(18, 0)  ,
@size_izquierdo		varchar(150)	,
@size_derecho		varchar(150)	=NULL,
@upc				varchar(150)	,
@cn_tag_num			bigint			,
@prod_cd			varchar(150)	,
@ctn_type_cd		varchar(150)	=NULL,
@create_iduser		int	,	
@cliente			int	=NULL,
@factura			int	=NULL,
@terminado			int	=NULL,
@mixto				int=NULL
AS
BEGIN


	SET NOCOUNT ON;
	if @po_item=99
	begin
		 INSERT INTO [Inventario].[dbo].[Inventario] 
				(id_CatProductos
				  ,id_status
				  ,id_cliente
				  ,id_factura
				  ,id_terminado
				  ,po_numero
				  ,po_item
				  ,cantidad
				  ,size_izquierdo
				  ,size_derecho
				  ,upc
				  ,cn_tag_num
				  ,prod_cd
				  ,ctn_type_cd
				  ,create_dtm
				  ,create_iduser
				  ,id_talla
				  ,update_dtm
				  ,update_iduser)
				VALUES(@id_CatProductos,
						1,
					   @cliente,
					   @factura,
					   @terminado,
					   @po_numero,
					   @po_item,
					   @cantidad,
					   @size_izquierdo,
					   @size_derecho,
					   @upc,
					   0,
					   @prod_cd,
					   @ctn_type_cd,
					   GETDATE(),
					   @create_iduser,
					   NULL,
					   NULL,
					   NULL
					   )
		SELECT @@IDENTITY

					  
	end



	if @po_item=66 or   @po_item=77 or @po_item=88 -- OR  @po_item=99
	begin 
		DECLARE @NUEVACAJA INT
		DECLARE @NUMERO_CAJA_MIN INT
		DECLARE @NUMERO_CAJA_ULTIMA INT
		DECLARE @NUMERO_CAJAS_REQUERIDAS INT =NULL
		DECLARE @cajasEscaneadasporTalla	INT
		SET @cajasEscaneadasporTalla=(SELECT count(*)  
			FROM  [Inventario].[dbo].[Inventario] with (nolock)
			WHERE po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho
			AND id_status<>4)


		SET @NUMERO_CAJAS_REQUERIDAS=(convert(int,(select [cantidadCajas]
										 FROM [Inventario].[dbo].catProductos with (nolock)
										 where po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho )) )


		SET @NUMERO_CAJA_ULTIMA=(
			(SELECT MAX(i.cn_tag_num)  
			FROM  [Inventario].[dbo].[Inventario] as i  with (nolock)
			WHERE po_numero=@po_numero  and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho
			AND I.id_status<>4))

				 update c
				 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] with (nolock) where po_numero=@po_numero and [po_item]=77)
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_numero=@po_numero
				 update c
				 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po_numero AND i.id_status<>4 
				 and i.size_izquierdo=@size_izquierdo
				 and i.size_derecho=@size_derecho 
				 )
				 from [Inventario].[dbo].[catProductos] as c
				  where  po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho 
			
		


		/*nuevo inicio */
		IF (@NUMERO_CAJAS_REQUERIDAS  IS NULL) OR (@cajasEscaneadasporTalla<@NUMERO_CAJAS_REQUERIDAS          ) 
		begin

		/*nuevo fin */
		/*ya estaba inicio*/
				SET @NUEVACAJA=ISNULL((SELECT MAX(cn_tag_num)+1 FROM [Inventario].[dbo].[Inventario] as i  with (nolock)
				WHERE i.po_numero=@po_numero 
				AND I.id_status<>4),1)

				 IF (SELECT MIN([numeroCaja])  FROM [Inventario].[dbo].[idBajaPO] with (nolock) WHERE po_numero=@po_numero AND [estatus]=1)>0
				 BEGIN
					SET @NUEVACAJA=(SELECT MIN([numeroCaja])  
					FROM [Inventario].[dbo].[idBajaPO]  with (nolock)
					WHERE po_numero=@po_numero  
					AND [estatus]=1)--  @

					SET @NUMERO_CAJA_MIN=(SELECT TOP 1 ID
					FROM [Inventario].[dbo].[idBajaPO]  with (nolock)
					WHERE po_numero=@po_numero  
					AND [estatus]=1 
					AND numeroCaja=@NUEVACAJA--  @
					)
					UPDATE b SET b.[estatus]=0 
					FROM [Inventario].[dbo].[idBajaPO] b
					WHERE ID=@NUMERO_CAJA_MIN

				 END

				 update c
				 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] with (nolock) where po_numero=@po_numero and [po_item]=77)
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_numero=@po_numero

				 update c
				 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po_numero  AND i.id_status<>4 
				 and i.size_izquierdo=@size_izquierdo
				 and i.size_derecho=@size_derecho 
				 )
				 from [Inventario].[dbo].[catProductos] as c
				 where  po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho 

				 
				  


				 if @po_item=66
				 begin
				INSERT INTO [Inventario].[dbo].[Inventario] 
				(id_CatProductos
				  ,id_status
				  ,id_cliente
				  ,id_factura
				  ,id_terminado
				  ,po_numero
				  ,po_item
				  ,cantidad
				  ,size_izquierdo
				  ,size_derecho
				  ,upc
				  ,cn_tag_num
				  ,prod_cd
				  ,color
				  ,create_dtm
				  ,create_iduser
				  ,id_talla
				  ,update_dtm
				  ,update_iduser)
				VALUES(@id_CatProductos,
						1,
					   @cliente,
					   @factura,
					   @terminado,
					   @po_numero,
					   @po_item,
					   @cantidad,
					   @size_izquierdo,
					   @size_derecho,
					   @upc,
					   @NUEVACAJA	,
					   @prod_cd,
					   @ctn_type_cd,
					   GETDATE(),
					   @create_iduser,
					   NULL,
					   NULL,
					   NULL
					   )
					   end 
					   else
					   begin
					   INSERT INTO [Inventario].[dbo].[Inventario] 
				(id_CatProductos
				  ,id_status
				  ,id_cliente
				  ,id_factura
				  ,id_terminado
				  ,po_numero
				  ,po_item
				  ,cantidad
				  ,size_izquierdo
				  ,size_derecho
				  ,upc
				  ,cn_tag_num
				  ,prod_cd
				  ,ctn_type_cd
				  ,create_dtm
				  ,create_iduser
				  ,id_talla
				  ,update_dtm
				  ,update_iduser)
				VALUES(@id_CatProductos,
						1,
					   @cliente,
					   @factura,
					   @terminado,
					   @po_numero,
					   @po_item,
					   @cantidad,
					   @size_izquierdo,
					   @size_derecho,
					   @upc,
					   @NUEVACAJA	,
					   @prod_cd,
					   @ctn_type_cd,
					   GETDATE(),
					   @create_iduser,
					   NULL,
					   NULL,
					   NULL
					   )
					   end
				SELECT @@IDENTITY

					  

		/*ya estaba fin*/
		end
		else
		begin
			select 0
		end
		/*nuevo fin */
	end 
	
	else if @po_item=44
	begin
	update c
				 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po_numero  AND i.id_status<>4 
				 and i.size_izquierdo=@size_izquierdo
				 and i.size_derecho=@size_derecho 
				 )
				 from [Inventario].[dbo].[catProductos] as c
				  where  po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho 

		INSERT INTO [Inventario].[dbo].[Inventario] 
		(id_CatProductos
		  ,id_status
		  ,id_cliente
		  ,id_factura
		  ,id_terminado
		  ,po_varchar
		  ,po_item
		  ,cantidad
		  ,size_izquierdo
		  ,size_derecho
		  ,upc
		  ,cn_tag_num
		  ,prod_cd
		  ,ctn_type_cd
		  ,create_dtm
		  ,create_iduser
		  ,id_talla
		  ,update_dtm
		  ,update_iduser)
		VALUES(@id_CatProductos,
				1,
			   @cliente,
			   @factura,
			   @terminado,
			   @po_varchar,
			   @po_item,
			   @cantidad,
			   @size_izquierdo,
			   @size_derecho,
			   @upc,
			   @cn_tag_num	,
			   @prod_cd,
			   @ctn_type_cd,
			   GETDATE(),
			   @create_iduser,
			   NULL,
			   NULL,
			   NULL
			   )

		SELECT @@IDENTITY
	end
	else if @po_item<>66  and @po_item<>77  and  @po_item<>88 and  @po_item<>99 and  @po_item<>44 AND  @po_item<>22 AND @po_item<>11
	begin
	update c
				 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po_numero  AND i.id_status<>4 
				 and i.size_izquierdo=@size_izquierdo
				 and i.size_derecho=@size_derecho 
				 )
				 from [Inventario].[dbo].[catProductos] as c
				  where  po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho 

		INSERT INTO [Inventario].[dbo].[Inventario] 
		(id_CatProductos
		  ,id_status
		  ,id_cliente
		  ,id_factura
		  ,id_terminado
		  ,po_numero
		  ,po_item
		  ,cantidad
		  ,size_izquierdo
		  ,size_derecho
		  ,upc
		  ,cn_tag_num
		  ,prod_cd
		  ,ctn_type_cd
		  ,create_dtm
		  ,create_iduser
		  ,id_talla
		  ,update_dtm
		  ,update_iduser)
		VALUES(@id_CatProductos,
				1,
			   @cliente,
			   @factura,
			   @terminado,
			   @po_numero,
			   @po_item,
			   @cantidad,
			   @size_izquierdo,
			   @size_derecho,
			   @upc,
			   @cn_tag_num	,
			   @prod_cd,
			   @ctn_type_cd,
			   GETDATE(),
			   @create_iduser,
			   NULL,
			   NULL,
			   NULL
			   )

		SELECT @@IDENTITY
	end
	else if @po_item=22	
	begin	
		if @mixto=1
		begin
			INSERT INTO [Inventario].[dbo].[Inventario] 
				(id_CatProductos
				  ,id_status
				  ,id_cliente
				  ,id_factura
				  ,id_terminado
				  ,po_numero
				  ,po_item
				  ,cantidad
				  ,size_izquierdo
				  ,size_derecho
				  ,upc
				  ,cn_tag_num
				  ,prod_cd
				  ,ctn_type_cd
				  ,create_dtm
				  ,create_iduser
				  ,id_talla
				  ,update_dtm
				  ,update_iduser
				  ,estilo
				  ,marca
				  ,mixto)
				VALUES(@id_CatProductos,
						1,
					   @cliente,
					   @factura,
					   @terminado,
					   @po_numero,
					   @po_item,
					   @cantidad,
					   @size_izquierdo,
					   @size_derecho,
					   @upc,
					   0,
					   @prod_cd,
					   @ctn_type_cd,
					   GETDATE(),
					   @create_iduser,
					   NULL,
					   NULL,
					   NULL,
					   @prod_cd,
					   'IFR',
					   @mixto
					)
				SELECT @@IDENTITY
			
		end
				else
				begin 
				INSERT INTO [Inventario].[dbo].[Inventario] 
						(id_CatProductos
						  ,id_status
						  ,id_cliente
						  ,id_factura
						  ,id_terminado
						  ,po_numero
						  ,po_item
						  ,cantidad
						  ,size_izquierdo
						  ,size_derecho
						  ,upc
						  ,cn_tag_num
						  ,prod_cd
						  ,ctn_type_cd
						  ,create_dtm
						  ,create_iduser
						  ,id_talla
						  ,update_dtm
						  ,update_iduser
						  ,estilo
						  ,marca
						  ,mixto)
						VALUES(@id_CatProductos,
								1,
							   @cliente,
							   @factura,
							   @terminado,
							   @po_numero,
							   @po_item,
							   @cantidad,
							   @size_izquierdo,
							   @size_derecho,
							   @upc,
							   0,
							   @prod_cd,
							   @ctn_type_cd,
							   GETDATE(),
							   @create_iduser,
							   NULL,
							   NULL,
							   NULL,
							   @prod_cd,
							   'IFR',
							   @mixto
							   )
							   
				SELECT @@IDENTITY
				--SELECT TOP 1 convert(decimal,upcCaja)
				--FROM [Inventario].[dbo].[tallas]
				--where size_izquierdo=@size_izquierdo
				--and tipo='IFR'
			end

	end



	else if @po_item=11
begin	
    DECLARE @NUEVACAJATYNDALE INT
    SET @NUEVACAJATYNDALE = ISNULL((SELECT MAX(cn_tag_num)+1 
                                     FROM [Inventario].[dbo].[Inventario] with (nolock)
                                     WHERE po_numero=@po_numero AND po_item=11 AND id_status<>4), 1)

    if @mixto=1
    begin
			INSERT INTO [Inventario].[dbo].[Inventario] 
				(id_CatProductos, id_status, id_cliente, id_factura, id_terminado, po_numero, po_item,
				 cantidad, size_izquierdo, size_derecho, upc, cn_tag_num, prod_cd, ctn_type_cd,
				 create_dtm, create_iduser, id_talla, update_dtm, update_iduser, estilo, marca, mixto)
				VALUES(@id_CatProductos, 1, @cliente, @factura, @terminado, @po_numero, @po_item,
				       @cantidad, @size_izquierdo, @size_derecho, @upc, @NUEVACAJATYNDALE, @prod_cd, @ctn_type_cd,
				       GETDATE(), @create_iduser, NULL, NULL, NULL, @prod_cd, 'TYNDALE', @mixto)
				SELECT @@IDENTITY
    end
    else
    begin
        INSERT INTO [Inventario].[dbo].[Inventario]
        (id_CatProductos, id_status, id_cliente, id_factura, id_terminado, po_numero, po_item, cantidad,
         size_izquierdo, size_derecho, upc, cn_tag_num, prod_cd, ctn_type_cd, create_dtm, create_iduser,
         id_talla, update_dtm, update_iduser, estilo, marca, mixto)
        VALUES(@id_CatProductos, 1, @cliente, @factura, @terminado, @po_numero, @po_item, @cantidad,
               @size_izquierdo, @size_derecho, @upc, @NUEVACAJATYNDALE, @prod_cd, @ctn_type_cd, GETDATE(), @create_iduser,
               NULL, NULL, NULL, @prod_cd, 'TYNDALE', @mixto)
        SELECT @@IDENTITY
    end
end
	

END







GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2018-10-11
-- Description:	Guardar en Inventario
-- =============================================
ALTER PROCEDURE [dbo].[GuardarInventarioBeans]
@id_CatProductos	bigINT				,
@po_numero			varchar(max)  ,
@po_varchar			varchar(350)	,
@po_item			varchar(350)	,
@cantidad			numeric(18, 0)  ,
@size_izquierdo		varchar(150)	,
@size_derecho		varchar(150)	,
@upc				varchar(150)	,
@cn_tag_num         int				,
@prod_cd			varchar(150)	,
@create_iduser		int	,	
@color				varchar(150)	,
@itemDescription    varchar(150)	
AS
BEGIN
	--DECLARE		@id_CatProductos	INT				
	--DECLARE		@po_numero			varchar(max)  
	--DECLARE		@po_varchar			varchar(350)	
	--DECLARE		@po_item			varchar(350)	
	--DECLARE		@cantidad			numeric(18, 0)  
	--DECLARE		@size_izquierdo		varchar(150)	
	--DECLARE		@size_derecho		varchar(150)	
	--DECLARE		@upc				varchar(150)	
	--DECLARE		@cn_tag_num         int				
	--DECLARE		@prod_cd			varchar(150)	
	--DECLARE		@create_iduser		int		
	--DECLARE		@color				varchar(150)	
	--DECLARE		@itemDescription    varchar(150)	

	--SET @id_CatProductos	='78590';
	--SET @po_numero			='1294';
	--SET @po_varchar			='1294';
	--SET @po_item			='55';
	--SET @cantidad			=14;
	--SET @size_izquierdo		='34';
	--SET @size_derecho		='32';
	--SET @upc				='715044694473';
	--SET @cn_tag_num			='165';
	--SET @prod_cd			='694';
	--SET @create_iduser		=57;
	--SET @color				='BLACK';
	--SET @itemDescription	='ORIGINAL BENS';



	
	SET NOCOUNT ON;

	/*   NUEVA FUNCIONALIDAD  */



DECLARE @NUEVACAJA INT
		DECLARE @NUMERO_CAJA_MIN INT
		DECLARE @NUMERO_CAJA_ULTIMA INT
		--DECLARE @NUMERO_CAJAS_REQUERIDAS INT =NULL
		DECLARE @cajasEscaneadasporTalla	INT
		SET @cajasEscaneadasporTalla=(SELECT count(*)  
			FROM  [Inventario].[dbo].[Inventario] with (nolock)
			WHERE po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho
			AND id_status<>4)


		--SET @NUMERO_CAJAS_REQUERIDAS=(convert(int,(select [cantidadCajas]
		--								 FROM [Inventario].[dbo].catProductos with (nolock)
		--								 where po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho )) )


		SET @NUMERO_CAJA_ULTIMA=(
			(SELECT MAX(i.cn_tag_num)  
			FROM  [Inventario].[dbo].[Inventario] as i  with (nolock)
			WHERE po_numero=@po_numero  and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho
			AND I.id_status<>4))

				 update c
				 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] with (nolock) where po_numero=@po_numero and [po_item]=77)
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_numero=@po_numero
				 update c
				 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po_numero AND i.id_status<>4 
				 and i.size_izquierdo=@size_izquierdo
				 and i.size_derecho=@size_derecho 
				 )
				 from [Inventario].[dbo].[catProductos] as c
				  where  po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho 
			
		
		/*nuevo inicio */
		--IF (@NUMERO_CAJAS_REQUERIDAS  IS NULL) OR (@cajasEscaneadasporTalla<@NUMERO_CAJAS_REQUERIDAS          ) 
		--begin

		/*nuevo fin */
		/*ya estaba inicio*/
				SET @NUEVACAJA=ISNULL((SELECT MAX(cn_tag_num)+1 FROM [Inventario].[dbo].[Inventario] as i  with (nolock)
				WHERE i.po_numero=@po_numero 
				AND I.id_status<>4),1)

				 -- Reusar un numero dado de baja solo si ninguna caja activa lo tiene (evita cartones repetidos, 2026-10-12)
				 UPDATE b SET b.[estatus]=0
				 FROM [Inventario].[dbo].[idBajaPO] b
				 WHERE b.po_numero=@po_numero AND b.[estatus]=1
				   AND EXISTS (SELECT 1 FROM [Inventario].[dbo].[Inventario] i WHERE i.po_numero=@po_numero AND i.cn_tag_num=b.numeroCaja AND i.id_status<>4)

				 IF (SELECT MIN([numeroCaja]) FROM [Inventario].[dbo].[idBajaPO] WHERE po_numero=@po_numero AND [estatus]=1)>0
				 BEGIN
					SET @NUEVACAJA=(SELECT MIN([numeroCaja]) FROM [Inventario].[dbo].[idBajaPO] WHERE po_numero=@po_numero AND [estatus]=1)
					UPDATE b SET b.[estatus]=0
					FROM [Inventario].[dbo].[idBajaPO] b
					WHERE b.po_numero=@po_numero AND b.[estatus]=1 AND b.numeroCaja=@NUEVACAJA
				 END

				 update c
				 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] with (nolock) where po_numero=@po_numero and [po_item]=77)
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_numero=@po_numero

				 update c
				 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po_numero  AND i.id_status<>4 
				 and i.size_izquierdo=@size_izquierdo
				 and i.size_derecho=@size_derecho 
				 )
				 from [Inventario].[dbo].[catProductos] as c
				 where  po_numero=@po_numero and size_izquierdo=@size_izquierdo and size_derecho=@size_derecho 

				 
		INSERT INTO [Inventario].[dbo].[Inventario] 
		(id_CatProductos
		  ,id_status
		  ,po_numero
		  ,po_varchar
		  ,po_item
		  ,cantidad
		  ,size_izquierdo
		  ,size_derecho
		  ,upc
		  ,cn_tag_num
		  ,prod_cd
		  ,ctn_type_cd
		  ,create_dtm
		  ,create_iduser
		  ,itemDescription
		  ,color
		  ,codigoDeBarras)
		VALUES(@id_CatProductos,
				1,
			   @po_numero,
			   @po_varchar,
			   @po_item,
			   @cantidad,
			   @size_izquierdo,
			   @size_derecho,
			   @upc,
			   @NUEVACAJA,
			   @prod_cd,
			   @itemDescription,
			   GETDATE(),
			   @create_iduser,
			   @itemDescription,
			   @color,
			   (select CONCAT(@po_varchar,'|',@prod_cd,'|',@size_izquierdo,'|',@size_derecho,'|',@cantidad,'|',RIGHT(REPLICATE('0', 5)+ CAST(@NUEVACAJA AS VARCHAR(5)), 5)) )
			   )

			   select CONCAT(@po_varchar,'|',@prod_cd,'|',@size_izquierdo,'|',@size_derecho,'|',@cantidad,'|',RIGHT(REPLICATE('0', 5)+ CAST(@NUEVACAJA AS VARCHAR(5)), 5)) as codigoBarrasTexto

			   --CONCAT(@po_varchar,@prod_cd,@size_izquierdo,@size_derecho,@cantidad,RIGHT(REPLICATE('0', 5)+ CAST(@NUEVACAJA AS VARCHAR(5)), 5)) as codigoBarras ,



			   /*   AQUI TERMINA NUEVA FUNCIONALIDAD  */


		/*   FUNCIONALIDAD ANTERIOR  */


			--			SET NOCOUNT ON;
			--		INSERT INTO [Inventario].[dbo].[Inventario] 
			--		(id_CatProductos
			--		  ,id_status
			--		  ,po_numero
			--		  ,po_varchar
			--		  ,po_item
			--		  ,cantidad
			--		  ,size_izquierdo
			--		  ,size_derecho
			--		  ,upc
			--		  ,cn_tag_num
			--		  ,prod_cd
			--		  ,ctn_type_cd
			--		  ,create_dtm
			--		  ,create_iduser
			--		  ,itemDescription
			--		  ,color)
			--		VALUES(@id_CatProductos,
			--				1,
			--			   @po_numero,
			--			   @po_varchar,
			--			   @po_item,
			--			   @cantidad,
			--			   @size_izquierdo,
			--			   @size_derecho,
			--			   @upc,
			--			   CONVERT(INT,(isnull((SELECT count(i.id) FROM  [Inventario].[dbo].[Inventario] i where i.po_item= @po_item and i.po_numero= @po_numero and i.prod_cd= @prod_cd 
			--			 and i.id_status!=4),0)))+1,
			--			   @prod_cd,
			--			   @itemDescription,
			--			   GETDATE(),
			--			   @create_iduser,
			--			   @itemDescription,
			--			   @color
			--			   )

			--SELECT CAST((SELECT @@IDENTITY) AS VARCHAR(max))



/* AQUI TERMINA  FUNCIONALIDAD ANTERIOR	*/
END


GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2022-06-16
-- Description:	Guardar  
-- =============================================
ALTER PROCEDURE [dbo].[GuardarPO]
@po					varchar(MAX),
@po_varchar         varchar(350),
@estilo				varchar(150),
@cantidad			decimal(18)  ,
@cantidadCajas		decimal(18)  ,
@upc				varchar(150),
@idSize				int,
@itemDescription    varchar(250),
@color			    varchar(150),
@escaneado			int,
@idusuario			int,
@marca				varchar(250)
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE  @RESPUESTA INT
	DECLARE @MARCAV INT
	if @marca ='BEANS' BEGIN  /*BENDAVIS*/
	 SET @MARCAV=55;
	END
	if @marca ='ROCKY' BEGIN
	 SET @MARCAV=66;
	END

	if @marca ='OLDNAVY' BEGIN
	 SET @MARCAV=44;
	END
	
	if @marca ='IFR' BEGIN
	 SET @MARCAV='33';
	END

	DECLARE @TallaIzq VARCHAR(50)
	DECLARE @TallaDer VARCHAR(50)

	SET @TallaIzq = (SELECT [size_izquierdo] FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)
	
	SET @TallaDer = (SELECT [size_derecho] FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)

	DECLARE @EXISTEN_TALLAS INT
	SET @EXISTEN_TALLAS=(select COUNT(*) 
						 from [Inventario].[dbo].[catProductos] 
						 where po_numero=@po 
						 and size_izquierdo=@TallaIzq and size_derecho=@TallaDer
						 )

	IF @EXISTEN_TALLAS>0
	BEGIN
		   set @RESPUESTA=  1;
	END
	ELSE 
	BEGIN


INSERT INTO [Inventario].[dbo].[catProductos]
      	  ([prod_cd]
      ,[po_numero]
	  ,[po_varchar]
      ,[po_item]
      ,[itemDescription]
      ,[color]
      ,[size_izquierdo]
      ,[size_derecho]
      ,[cantidad]
	  /*nuevo inicio */
      ,[cantidadCajas]
	  /*nuevo fin */
      ,[upc]
      ,[escaneado]
      ,create_iduser
      ,create_dtm
      ,update_iduser
      ,update_dtm
      ,delete_iduser
      ,delete_dtm
	  ,marca
	  )
	VALUES(@estilo,
		  @po,
		   @po_varchar,
		   @MARCAV,
		   @itemDescription,
		   @color,
		   @TallaIzq , 
		   @TallaDer,
		   Convert(numeric(18, 0),@cantidad),
	  /*nuevo inicio */
		    Convert(numeric(18, 0),@cantidadCajas),
	  /*nuevo fin */
		   @upc,
		   0,
		   @idusuario,
		   GETDATE(),
		   NULL,
		   NULL,
		   NULL,
		   NULL,
		   @marca
		   )

		 --SELECT @@IDENTITY

		  
 update c
 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po)
 from [Inventario].[dbo].[catProductos] as c
  where c.po_numero=@po


  update c
 set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po 
 and i.size_izquierdo=(SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)
 and i.size_derecho=(SELECT [size_derecho]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize) 
 )
 from [Inventario].[dbo].[catProductos] as c
 where  po_numero=@po and size_izquierdo=(SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize) and size_derecho=(SELECT [size_derecho]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize) 


		 set @RESPUESTA=  0;

end

	SELECT @RESPUESTA as RESPUESTA
END

GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2022-06-16
-- Description:	Guardar en GuardarBens  --55
-- =============================================
ALTER PROCEDURE [dbo].[GuardarSaftech]
@po					varchar(max),
@po_varchar         varchar(350),
@estilo				varchar(150),
@cantidad			decimal(18)  ,
@upc				varchar(150),
@idSize				int,
@itemDescription    varchar(250),
@color			    varchar(150),
@escaneado			int,
@idusuario			int
AS
BEGIN
	SET NOCOUNT ON;



	
	DECLARE @TallaIzq VARCHAR(50)
	DECLARE @TallaDer VARCHAR(50)
	DECLARE  @RESPUESTA INT

	SET @TallaIzq = (SELECT [size_izquierdo] FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)
	
	SET @TallaDer = (SELECT [size_derecho] FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)


	
	DECLARE @EXISTEN_TALLAS INT
	SET @EXISTEN_TALLAS=(select COUNT(*) 
						 from [Inventario].[dbo].[catProductos] 
						 where po_numero=@po 
						 and size_izquierdo=@TallaIzq 
						 and size_derecho=@TallaDer)

	IF @EXISTEN_TALLAS>0
	BEGIN
		  set @RESPUESTA=  1;
	END
	ELSE 
	BEGIN


			INSERT INTO [Inventario].[dbo].[catProductos]
      				  ([prod_cd]
				  ,[po_numero]
				  ,[po_varchar]
				  ,[po_item]
				  ,[itemDescription]
				  ,[color]
				  ,[size_izquierdo]
				  ,[size_derecho]
				  ,[cantidad]
				  /*nuevo inicio */
				  ,[cantidadCajas]
				  /*nuevo fin */
				  ,[upc]
				  ,[escaneado]
				  ,create_iduser
				  ,create_dtm
				  ,update_iduser
				  ,update_dtm
				  ,delete_iduser
				  ,delete_dtm
				  )
				VALUES(@estilo,
					  @po,
					   @po_varchar,
					   33,
					   @itemDescription,
					   @color,
					   (SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize),
					   (SELECT [size_derecho]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize),
					   Convert(numeric(18, 0),@cantidad),
				  /*nuevo inicio */
					   0,
				  /*nuevo fin */
					   @upc,
					   0,
					   @idusuario,
					   GETDATE(),
					   NULL,
					   NULL,
					   NULL,
					   NULL
					   )

					-- SELECT @@IDENTITY

		  
			 update c
			 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po and [po_item]=55)
			 from [Inventario].[dbo].[catProductos] as c
			  where c.po_numero=@po



		 set @RESPUESTA=  0


		 end
		 
	SELECT @RESPUESTA as RESPUESTA
END

GO
-- =============================================
-- Author:		Edgar Madrigal
-- Create date: 2022-06-16
-- Description:	Guardar en GuardarZumies
-- EXEC GuardarZumies '9876543210','ESTILO1',2,1,'321',292,'XXXXX','VERDE',0,37
-- =============================================
ALTER PROCEDURE [dbo].[GuardarZumies]
@po					varchar(max),
@estilo				varchar(150),
@cantidad			decimal(18)  ,
@cantidadCajas		decimal(18)  ,
@upc				varchar(150),
@idSize				int,
@itemDescription    varchar(250),
@color			    varchar(150),
@escaneado			int,
@idusuario			int
AS
BEGIN
	SET NOCOUNT ON;
	DECLARE @Talla VARCHAR(50)
	SET @Talla = (SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize)

	DECLARE  @RESPUESTA INT

	
	DECLARE @EXISTEN_TALLAS INT
	SET @EXISTEN_TALLAS=(select COUNT(*) 
						 from [Inventario].[dbo].[catProductos] 
						 where po_numero=@po 
						 and size_izquierdo=@Talla )

	IF @EXISTEN_TALLAS>0
	BEGIN
		  SET @RESPUESTA= 1;
	END
	ELSE 
	BEGIN
	
	SET NOCOUNT ON;
		INSERT INTO [Inventario].[dbo].[catProductos]
      			  ([prod_cd]
			  ,[po_numero]
			  ,[po_item]
			  ,[itemDescription]
			  ,[color]
			  ,[size_izquierdo]
			  ,[cantidad]
			  /*nuevo inicio */
			  ,[cantidadCajas]
			  /*nuevo fin */
			  ,[upc]
			  ,[escaneado]
			  ,create_iduser
			  ,create_dtm
			  ,update_iduser
			  ,update_dtm
			  ,delete_iduser
			  ,delete_dtm
			  )
			VALUES(@estilo,
				  @po,
				   77,
				   @itemDescription,
				   @color,
				   @Talla,
				   Convert(numeric(18, 0),@cantidad),
			  /*nuevo inicio */
				   @cantidadCajas,
			  /*nuevo fin */
				   @upc,
				   0,
				   @idusuario,
				   GETDATE(),
				   NULL,
				   NULL,
				   NULL,
				   NULL
				   )

				-- SELECT @@IDENTITY

		  
				 update c
				 set c.totalCajasPO=( select sum([cantidadCajas]) from [Inventario].[dbo].[catProductos] where po_numero=@po and [po_item]=77)
				 from [Inventario].[dbo].[catProductos] as c
				  where c.po_numero=@po


				  update c
				  set c.escaneado=( select count(i.id) from [Inventario].[dbo].[Inventario] as i where i.po_numero=@po AND i.id_status<>4 
				  and i.size_izquierdo=(SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize))
								 from [Inventario].[dbo].[catProductos] as c
								  where  po_numero=@po and size_izquierdo=(SELECT [size_izquierdo]  FROM [Inventario].[dbo].[tallas] WHERE id=@idSize) 



		   SET @RESPUESTA= 0;

		 end

		 SELECT @RESPUESTA as RESPUESTA

END

GO
