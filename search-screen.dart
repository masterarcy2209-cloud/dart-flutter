import 'dart:developer' as developer;
import 'dart:math';

import 'package:edumarkaz/blocs/search/searchmain_bloc.dart';
import 'package:edumarkaz/blocs/search/searchmain_event.dart';
import 'package:edumarkaz/blocs/search/searchmain_state.dart';
import 'package:edumarkaz/components/bottom_nav_bar.dart';
import 'package:edumarkaz/components/course_related/course_card.dart';
import 'package:edumarkaz/components/course_related/course_list_item.dart';
import 'package:edumarkaz/components/education_center_list_item.dart';
import 'package:edumarkaz/components/teacher_list_item.dart';
import 'package:edumarkaz/constants/search_animation_words.dart';
import 'package:edumarkaz/core/new_temp_user_manager.dart';
import 'package:edumarkaz/l10n/app_localizations.dart';
import 'package:edumarkaz/models/course_model/course_model.dart';
import 'package:edumarkaz/models/enum_types/region_enum.dart';
import 'package:edumarkaz/models/enum_types/search_domain.dart';
import 'package:edumarkaz/models/enum_types/sort_by.dart';
import 'package:edumarkaz/models/enum_types/subject_category/subject_category.dart';
import 'package:edumarkaz/models/user_models/education_center_model.dart';
import 'package:edumarkaz/models/user_models/eduteacher_model.dart';
import 'package:edumarkaz/repository/real_repo/user_details/user_details.dart';
import 'package:edumarkaz/screens/search/animated_search.dart';
import 'package:edumarkaz/screens/search/choice_chips.dart';
import 'package:edumarkaz/screens/search/pc_filter_dialog.dart';
import 'package:edumarkaz/screens/search/search_bar_main.dart';
import 'package:edumarkaz/utils/device_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'filter_dialog.dart';
import 'sort_dialog.dart';
// Font Names
import 'package:edumarkaz/constants/text_style.dart';

class SearchScreenMain extends StatefulWidget {
  const SearchScreenMain({super.key});

  @override
  State<SearchScreenMain> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreenMain>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  @override
  bool get wantKeepAlive => true;

  final TextEditingController _searchController = TextEditingController();
  late AnimationController _parallaxController;
  late Animation<double> _parallaxAnimation;
  SearchDomain _selectedDomain = SearchDomain.courses;

  // Filter values
  RangeValues _priceRange = const RangeValues(500000, 6500000);
  RangeValues _gradeRange = const RangeValues(1, 11);
  SortBy _selectedSort = SortBy.priceAsc;
  double _minRating = 1;
  Region _region = Region.all;
  SubjectCategoryType _categoryType = SubjectCategoryType.all;
  bool _isPriceFilterOn = false;
  bool _isGradeFilterOn = false;
  bool _isRatingFilterOn = false;

  @override
  void initState() {
    super.initState();
    _parallaxController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    );
    _parallaxAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _parallaxController,
      curve: Curves.linear,
    ));
    _parallaxController.repeat();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _performSearch();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _parallaxController.dispose();
    super.dispose();
  }

  void _performSearch() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      context.read<SearchMainBloc>().add(SearchQueryUpdated(query));
    }
    context.read<SearchMainBloc>().add(
      PerformSearch(
        query: query.isEmpty ? null : query,
        domain: _selectedDomain,
        isPriceFilterOn: _isPriceFilterOn,
        minprice: _isPriceFilterOn ? _priceRange.start.toInt() : null,
        maxprice: _isPriceFilterOn ? _priceRange.end.toInt() : null,
        isGradeFilterOn: _isGradeFilterOn,
        mingrade: _isGradeFilterOn ? _gradeRange.start.toInt() : null,
        maxgrade: _isGradeFilterOn ? _gradeRange.end.toInt() : null,
        isRatingFilterOn: _isRatingFilterOn,
        region: _region,
        sortBy: _selectedSort,
        categoryType: _categoryType,
        rating: _isRatingFilterOn ? _minRating.toString() : null,
      ),
    );
  }

  void _showSortBottomSheet() {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    // Add a small delay to ensure proper layout
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(screenWidth * 0.05),
          ),
        ),
        builder: (context) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: screenHeight * 0.6,
              minHeight: screenHeight * 0.3,
            ),
            child: SortBottomSheet(
              selectedSortBy: _selectedSort,
              onSortSelected: (sortBy) {
                setState(() {
                  _selectedSort = sortBy;
                });
                _performSearch();
                Navigator.pop(context);
              },
            ),
          );
        },
      );
    });
  }

  void _showFilterBottomSheet() {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        constraints: BoxConstraints(
          maxWidth: screenWidth, // Ensure full screen width
          minWidth: screenWidth, // Ensure full screen width
        ),
        builder: (context) {
          return SizedBox(
            width: screenWidth, // Explicitly set full screen width
            child: FilterBottomSheet(
              priceRange: _priceRange,
              gradeRange: _gradeRange,
              categoryType: _categoryType,
              selectedRegion: _region,
              minRating: _minRating,
              isPriceFilterOn: _isPriceFilterOn,
              isGradeFilterOn: _isGradeFilterOn,
              isRatingFilterOn: _isRatingFilterOn,
              enableCategoryFilter: _selectedDomain == SearchDomain.courses,
              enableGradeFilter: _selectedDomain == SearchDomain.courses,
              enablePriceFilter: _selectedDomain == SearchDomain.courses,
              onApplyFilters: (filters) {
                setState(() {
                  _priceRange = filters.priceRange;
                  _gradeRange = filters.gradeRange;
                  _minRating = filters.minRating;
                  _isPriceFilterOn = filters.isPriceFilterOn;
                  _isGradeFilterOn = filters.isGradeFilterOn;
                  _region = filters.selectedRegion;
                  _isRatingFilterOn = filters.isRatingFilterOn;
                  _categoryType = filters.subjectCategoryType;
                });
                _performSearch();
                Navigator.pop(context);
              },
            ),
          );
        },
      );
    });
  }

  void _showPCFilterDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder:
          (context) => PCFilterDialog(
            priceRange: _priceRange,
            gradeRange: _gradeRange,
            minRating: _minRating,
            isPriceFilterOn: _isPriceFilterOn,
            isGradeFilterOn: _isGradeFilterOn,
            isRatingFilterOn: _isRatingFilterOn,
            selectedRegion: _region,
            categoryType: _categoryType,
            selectedSortBy: _selectedSort,
            onApplyFilters: (filters) {
              setState(() {
                _priceRange = filters.priceRange;
                _gradeRange = filters.gradeRange;
                _minRating = filters.minRating;
                _isPriceFilterOn = filters.isPriceFilterOn;
                _isGradeFilterOn = filters.isGradeFilterOn;
                _region = filters.selectedRegion;
                _isRatingFilterOn = filters.isRatingFilterOn;
                _categoryType = filters.subjectCategoryType;
                _selectedSort = filters.selectedSortBy;
              });
              _performSearch();
            },
            enableCategoryFilter: _selectedDomain == SearchDomain.courses,
            enableRegionFilter: true,
            enableGradeFilter: _selectedDomain == SearchDomain.courses,
            enablePriceFilter: _selectedDomain == SearchDomain.courses,
            enableRatingFilter: true,
            enableSortFilter: true,
          ),
    );
  }

  void _handleFilterTap() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (false) {
      _showPCFilterDialog();
    } else {
      _showFilterBottomSheet();
    }
  }


  @override
  Widget build(BuildContext context) {
    super.build(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final topPadding = MediaQuery.of(context).padding.top;
    final chipHeight=screenHeight * 0.060;
    final l10n=AppLocalizations.of(context)!;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(110),
        child: AnimatedBuilder(
          animation: _parallaxAnimation,
          builder: (context, child) {
            return Stack(
              children: [
                // Background gradient
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue[500]!, Colors.blue[600]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
                // Background clouds - slowest movement
                Positioned(
                  left: -100 + (_parallaxAnimation.value * 50),
                  top: -20 + (sin(_parallaxAnimation.value * 2 * pi) * 5),
                  child: Opacity(
                    opacity: 0.3,
                    child: Image.asset(
                      'assets/images/left.png', // Replace with your left cloud PNG path
                      width: 120,
                      height: 80,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 120,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(40),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Middle clouds - medium movement
                Positioned(
                  right: -80 + (_parallaxAnimation.value * 70),
                  top: 10 + (cos(_parallaxAnimation.value * 1.5 * pi) * 8),
                  child: Opacity(
                    opacity: 0.4,
                    child: Image.asset(
                      'assets/images/between.png', // Replace with your between cloud PNG path
                      width: 100,
                      height: 60,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 100,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(30),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Foreground clouds - fastest movement
                Positioned(
                  left: 50 + (_parallaxAnimation.value * 100),
                  top: 40 + (sin(_parallaxAnimation.value * 3 * pi) * 3),
                  child: Opacity(
                    opacity: 0.5,
                    child: Image.asset(
                      'assets/images/right.png', // Replace with your right cloud PNG path
                      width: 90,
                      height: 50,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 90,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(25),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Additional floating clouds for more depth
                Positioned(
                  right: 30 + (_parallaxAnimation.value * -60),
                  top: 60 + (cos(_parallaxAnimation.value * 2.5 * pi) * 4),
                  child: Opacity(
                    opacity: 0.25,
                    child: Image.asset(
                      'assets/images/left.png', // Reuse left cloud PNG
                      width: 70,
                      height: 45,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 70,
                          height: 45,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Content overlay
                SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Field
                      SizedBox(height: screenHeight * 0.03),

                      // Chips Row
                      AnimatedSearchInputField(
                        controller: _searchController,
                        onSearch: (){
                          _performSearch();
                        },
                        keywords: getLocalizedCourseKeywords(context),
                      ),

                      // Domain tabs


                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),


      body: SafeArea(
        top: true,
        child: Column(
          children: [
            // Top spacing
            SizedBox(height: screenHeight * 0.01),
            // Search bar
            





            // Domain tabs

            GlassmorphismChoiceChips(
              items: SearchDomainExtension.getAllAsEnum(),
              selectedItem: _selectedDomain,
              getDisplayName: (domain, context) => domain.getDisplayName(context),
              onItemSelected: (domain) {
                setState(() {
                  _selectedDomain = domain;
                });
                context.read<SearchMainBloc>().add(SearchDomainUpdated(domain));
                _performSearch();
              },
              fontFamily: 'fontAfacad',
            ),

            SizedBox(height: screenHeight * 0.01),
            // Filter and Sort buttons
            Container(
              margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.04),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: screenHeight * 0.05,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent,
                        borderRadius: BorderRadius.circular(
                          screenHeight * 0.0125,
                        ),

                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.05),
                            blurRadius: screenWidth * 0.015,
                            offset: Offset(0, screenHeight * 0.001),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            screenHeight * 0.0120,
                          ),
                          onTap:
                              _handleFilterTap, // Fixed: Use the wrapper function
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.filter_list,
                                color: Colors.white,
                                size: screenHeight * 0.0225,
                              ),
                              SizedBox(width: screenWidth * 0.02),
                              Text(
                                l10n.filter,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: screenHeight * 0.0175,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: fontApercu,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.04),
                  if (true)
                    Expanded(
                      child: Container(
                        height: screenHeight * 0.05,
                        decoration: BoxDecoration(
                          color: Colors.blueAccent,
                          borderRadius: BorderRadius.circular(
                            screenHeight * 0.0125,
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.05),
                              blurRadius: screenHeight * 0.0075,
                              offset: Offset(0, screenHeight * 0.001),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              screenHeight * 0.0120,
                            ),
                            onTap: _showSortBottomSheet,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.sort,
                                  color: Colors.white,
                                  size: screenHeight * 0.0200,
                                ),
                                SizedBox(width: screenWidth * 0.02),
                                Text(
                                  l10n.sort,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: screenHeight * 0.0160,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: fontApercu,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: screenHeight * 0.01),
            // Results
            Expanded(
              child: BlocBuilder<SearchMainBloc, SearchMainState>(
                builder: (context, state) {
                  if (state is SearchInitial) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search,
                            size: screenWidth * 0.15,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: screenHeight * 0.02),
                          Text(
                            l10n.searchCoursesCentersTeachers,
                            style: TextStyle(
                              fontSize: screenWidth * 0.04,
                              color: Colors.grey[600],
                              fontFamily: fontAfacad,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  } else if (state is SearchLoading) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: screenWidth * 0.12,
                            height: screenWidth * 0.12,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.blue[600]!,
                              ),
                              strokeWidth: screenWidth * 0.008,
                            ),
                          ),
                          SizedBox(height: screenHeight * 0.02),
                          Text(
                            'Qidirmoqda',
                            style: TextStyle(
                              fontSize: screenWidth * 0.04,
                              color: Colors.blue[600],
                              fontWeight: FontWeight.w500,
                              fontFamily: fontAfacad,
                            ),
                          ),
                        ],
                      ),
                    );
                  } else if (state is SearchLoaded) {
                    if (state.results.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: screenWidth * 0.15,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: screenHeight * 0.02),
                            Text(
                              'No results found',
                              style: TextStyle(
                                fontSize: screenWidth * 0.045,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[700],
                                fontFamily: fontApercu,
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            Text(
                              'Try adjusting your search or filters',
                              style: TextStyle(
                                fontSize: screenWidth * 0.035,
                                color: Colors.grey[500],
                                fontFamily: fontAfacad,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: EdgeInsets.all(screenWidth * 0.04),
                      itemCount:
                          state.hasMore
                              ? state.results.length + 1
                              : state.results.length,
                      itemBuilder: (context, index) {
                        // Load More Button
                        if (index == state.results.length && state.hasMore) {
                          return Container(
                            margin: EdgeInsets.symmetric(
                              vertical: screenHeight * 0.02,
                            ),
                            height: screenHeight * 0.06,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.blue[600]!, Colors.blue[500]!],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(
                                screenWidth * 0.03,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blue.withOpacity(0.3),
                                  blurRadius: screenWidth * 0.02,
                                  offset: Offset(0, screenHeight * 0.002),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  screenWidth * 0.03,
                                ),
                                onTap:
                                    state.isLoadingMore
                                        ? null
                                        : () {
                                          context.read<SearchMainBloc>().add(
                                            LoadMoreResults(
                                              domain: _selectedDomain,
                                            ),
                                          );
                                        },
                                child: Center(
                                  child:
                                      state.isLoadingMore
                                          ? Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                height: screenWidth * 0.05,
                                                width: screenWidth * 0.05,
                                                child: CircularProgressIndicator(
                                                  strokeWidth:
                                                      screenWidth * 0.005,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              ),
                                              SizedBox(
                                                width: screenWidth * 0.03,
                                              ),
                                              Text(
                                                'Loading...',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: screenWidth * 0.04,
                                                  fontWeight: FontWeight.w600,
                                                  fontFamily: fontAfacad,
                                                ),
                                              ),
                                            ],
                                          )
                                          : Text(
                                            'Load More',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: screenWidth * 0.04,
                                              fontWeight: FontWeight.w600,
                                              fontFamily: fontAfacad,
                                            ),
                                          ),
                                ),
                              ),
                            ),
                          );
                        }

                        final item = state.results[index];
                        try {
                          if (item is EducationCenter) {
                            print("idcenter is ");
                            print(item.id);
                            return Container(
                              margin: EdgeInsets.only(
                                bottom: screenHeight * 0.015,
                              ),
                              child: EducationCenterListItem(
                                id: item.id,
                                avatarImage: item.profileImage,
                                name: item.fullname ?? '',
                                location: item.location ?? '',
                                description: item.description ?? '',
                                rScore: item.rScore,
                                reviewRating: item.rating!.toDouble(),
                                isAssetImage: false,
                                compact: false,
                                onTap: () async {
                                  final tempUser = await GetUserDetailsApi()
                                      .getUserDetails(item.id);
                                  NewTempuserManager.instance.setUser(tempUser);
                                  context.push("/educenter-profile/${item.id}");
                                },
                              ),
                            );
                          }
                          if (item is CourseModel) {
                            return Container(
                              margin: EdgeInsets.only(
                                bottom: screenHeight * 0.015,
                              ),
                              child: CourseListItemNew(
                                id: item.id,
                                title: item.name,
                                ownerId: item.ownerId!,
                                courseModel: item,
                                subtitle: item.description,
                                grade: item.grade,
                                location: item.region.name,
                                imageUrl: item.images.first.displayPath,
                                rating: item.rating ?? 0.0,
                                price: item.price.toDouble(),
                                discountPrice: (item.isPartner?? false)? item.price*0.90: null,
                                views: item.viewNumber,
                              ),
                            );
                          }
                          if (item is EduTeacherModel) {
                            return Container(
                              margin: EdgeInsets.only(
                                bottom: screenHeight * 0.015,
                              ),
                              child: TeacherListItem(
                                id: item.id,
                                name: "${item.name} ${item.surname}",
                                description: item.bio,
                                subjectCategoryType:
                                    item
                                        .subjectCategoryType
                                        .toStringSubjectCategory,
                                avatarUrl: item.profileImage,
                                rating: item.rating,
                                avatarSize: 80,
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        } catch (e, st) {
                          print("Error rendering item: $e\n$st");
                          return const SizedBox.shrink();
                        }
                      },
                    );
                  } else if (state is SearchError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: screenWidth * 0.15,
                            color: Colors.red[400],
                          ),
                          SizedBox(height: screenHeight * 0.02),
                          Text(
                            'Xatolik',
                            style: TextStyle(
                              fontSize: screenWidth * 0.045,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                              fontFamily: fontApercu,
                            ),
                          ),
                          SizedBox(height: screenHeight * 0.01),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: screenWidth * 0.08,
                            ),
                            child: Text(
                              state.message,
                              style: TextStyle(
                                fontSize: screenWidth * 0.035,
                                color: Colors.grey[600],
                                fontFamily: fontAfacad,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(),
    );
  }
}
