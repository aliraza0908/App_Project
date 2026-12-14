import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../../shared/widgets/media.dart';

class PortfolioPage extends StatelessWidget {
  const PortfolioPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Your portfolio',subtitle:'Show your best work, not just your qualifications.',tag:'STUDENT / SHOWCASE',children:[
 HeroBanner(heading:'Proof of what you can create.',caption:'Help future collaborators understand your strengths.',cta:'Add project',onTap:()=>Nav.go(context,'add_portfolio_project')),
 if(s.loading&&s.portfolio.isEmpty)const SkeletonList(count:2),if(!s.loading&&s.portfolio.isEmpty)EmptyState(icon:Icons.collections_bookmark_outlined,title:'Your portfolio is empty',message:'Add your first project to showcase your work to clients.',ctaLabel:'Add project',onCta:()=>Nav.go(context,'add_portfolio_project')),
 for(final item in s.portfolio)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[NetworkCover(category:'Development',height:125,imageUrl:s.portfolioImages[item]),const SizedBox(height:12),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.folder_special_outlined,color:Pal.olive),title:Text(item),subtitle:Text(s.portfolioDetails[item]??'Portfolio project'),trailing:IconButton(tooltip:'Delete portfolio item',icon:const Icon(Icons.delete_outline),onPressed:()=>s.removePortfolio(item)))])),
 ]);
  }
}

